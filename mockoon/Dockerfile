# Mockoon для QA-сборки: то же окружение, что у разработчиков, на публичном HTTPS (D57).
# Контекст сборки — корень репозитория: банк вопросов лежит в question_bank/ (AG-0036).
# Деплой — render.yaml в корне, инструкция — docs/install.md.
FROM mockoon/cli:9.9.0

COPY --chown=mockoon mockoon/alimentgo_mock.json /home/mockoon/data/alimentgo_mock.json
COPY --chown=mockoon mockoon/files /home/mockoon/data/files
# Роут GET /question-bank читает ../question_bank/v4.json относительно файла окружения.
COPY --chown=mockoon question_bank/v4.json /home/mockoon/question_bank/v4.json

# Render по умолчанию ждёт веб-сервис на 10000.
EXPOSE 10000

CMD ["--data", "/home/mockoon/data/alimentgo_mock.json", "--port", "10000"]
