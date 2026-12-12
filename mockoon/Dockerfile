# Mockoon для QA-сборки: то же окружение, что у разработчиков, на публичном HTTPS (D57).
# Контекст сборки — корень репозитория: банк вопросов лежит в сабмодуле спеки spec/question_bank/ (AG-0036, D95).
# Без инициализированного spec/ сборка падает на COPY банка — громко, а не мок без банка.
# Деплой — render.yaml в корне, инструкция — docs/install.md.
FROM mockoon/cli:9.9.0

COPY --chown=mockoon mockoon/alimentgo_mock.json /home/mockoon/data/alimentgo_mock.json
COPY --chown=mockoon mockoon/files /home/mockoon/data/files
# Роут GET /question-bank читает ../spec/question_bank/v5.json относительно файла окружения.
COPY --chown=mockoon spec/question_bank/v5.json /home/mockoon/spec/question_bank/v5.json

# Render по умолчанию ждёт веб-сервис на 10000.
EXPOSE 10000

CMD ["--data", "/home/mockoon/data/alimentgo_mock.json", "--port", "10000"]
