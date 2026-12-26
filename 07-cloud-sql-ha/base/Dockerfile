# Node 22, sem root
FROM node:22-slim
WORKDIR /usr/src/app
COPY package.json ./
RUN npm install --omit=dev --no-fund
COPY . .
USER node
EXPOSE 3000
CMD ["node", "src/index.js"]
