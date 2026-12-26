"""Cloud Run Function: recebe o formulario de RH e cria o usuario no Moodle (REST)."""
import os
import re
import secrets

import requests
from flask_cors import cross_origin

ORIGEM = os.environ.get("ORIGEM_PERMITIDA", "https://storage.googleapis.com")
ERRO = "Error, contact your system administrator!"


@cross_origin(origins=[ORIGEM])
def receive_request(request):
    nome, sobrenome, email = (
        request.form.get(c, "").strip() for c in ("inputName", "inputLastname", "inputEmail")
    )
    if not (nome and sobrenome and re.fullmatch(r"[^@\s]+@[^@\s]+\.[^@\s]+", email)):
        print("RR:ERROR:PARAMETER_NOT_FOUND")
        return ERRO, 400
    if moodle_user_create(email, nome, sobrenome):
        return "Request received successfully."
    print("RR:ERROR:USER_CREATION_FAILED")
    return ERRO, 502


def moodle_user_create(email, nome, sobrenome):
    # O Moodle so aceita usuario em minusculas, com letras, numeros e . _ -
    usuario = re.sub(r"[^a-z0-9._-]", "", email.split("@")[0].lower())
    dados = {
        "wstoken": os.environ["MOODLE_TOKEN"].strip(),  # no corpo, fora da URL e dos logs do Apache
        "wsfunction": "core_user_create_users",
        "moodlewsrestformat": "json",
        "users[0][username]": usuario,
        "users[0][email]": email,
        "users[0][firstname]": nome,
        "users[0][lastname]": sobrenome,
        # Senha aleatoria por usuario (a politica padrao pede maiuscula, minuscula, numero e simbolo)
        "users[0][password]": "Aa1!" + secrets.token_urlsafe(16),
    }
    try:
        r = requests.post(
            f"http://{os.environ['MOODLE_SERVER']}/webservice/rest/server.php", data=dados, timeout=20
        )
        r.raise_for_status()
        corpo = r.json()
    except (requests.RequestException, ValueError) as e:
        print("Result: " + type(e).__name__)
        return False
    if isinstance(corpo, list) and corpo and "id" in corpo[0]:
        print(f"Result: user created in Moodle: {corpo}")
        return True
    if isinstance(corpo, dict):
        corpo = {c: corpo.get(c) for c in ("errorcode", "message", "debuginfo") if corpo.get(c)}
    print(f"Result: {corpo}")
    return False
