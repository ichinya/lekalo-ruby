# lekalo-ruby

Определяет Gemfile и сообщает о признаке языка Ruby. Сервис передаёт наблюдения в `lekalo init --adopt`.

## Запуск

Установите системный Ruby с библиотекой `json`. На Linux интерпретатор
должен находить свои библиотеки в системных каталогах без переменных
`RUBYLIB` и `LD_LIBRARY_PATH`. Тесты запускаются командой `ruby test/discovery_test.rb`.

В `lekalo.yaml` выберите пакет. Команда пакета запускает
`ruby services/lekalo-ruby-discovery.rb`.

```yaml
schema: lekalo/runtime-config/v1
services:
  discovery/ruby: gh/ichinya/lekalo-ruby
```

Выполните `lekalo runtime lock`, `lekalo runtime check` и `lekalo init --adopt --dry-run`.
При переходе на новую версию пакета обновите блокировку. Сервис поддерживает
`discovery.describe` и `discovery.inspect` и читает только имена файлов,
которые передал хост.
