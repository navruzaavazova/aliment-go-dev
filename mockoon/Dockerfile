# Mockoon для QA-сборки: то же окружение, что у разработчиков, на публичном HTTPS (D57).
# Контекст сборки — папка mockoon/. Деплой — render.yaml в корне, инструкция — docs/install.md.
FROM mockoon/cli:9.9.0

COPY --chown=mockoon alimentgo_mock.json /home/mockoon/data/alimentgo_mock.json
COPY --chown=mockoon files /home/mockoon/data/files

# Render по умолчанию ждёт веб-сервис на 10000.
EXPOSE 10000

CMD ["--data", "/home/mockoon/data/alimentgo_mock.json", "--port", "10000"]
