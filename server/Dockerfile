FROM node:22-alpine
WORKDIR /app
COPY proxy.mjs start.mjs ./
ENV HOST=0.0.0.0
USER node
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s CMD ["node","-e","fetch('http://127.0.0.1:'+(process.env.PORT ?? 8080)+'/healthz').then(r=>process.exit(r.ok?0:1))"]
CMD ["node","start.mjs"]
