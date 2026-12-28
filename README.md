# lekalo-ruby

Определяет Gemfile и сообщает о признаке языка Ruby. Сервис передаёт наблюдения в `lekalo init --adopt`.

## Нативный сервис

Из корня репозитория запустите тесты и установите бинарник с помощью Rust 1.89 или новее.

```sh
cargo test --locked --manifest-path crates/discovery/Cargo.toml
cargo install --locked --path crates/discovery
```

Добавьте каталог с `lekalo-ruby-discovery` в PATH и выберите сервис в `lekalo.yaml`.

```yaml
schema: lekalo/runtime-config/v1
components: {}
services:
  discovery/ruby:
    command:
      - lekalo-ruby-discovery
```

Выполните `lekalo runtime lock`, затем `lekalo init --adopt --dry-run`.
Сервис поддерживает `discovery.describe` и `discovery.inspect`. Он читает
только переданные хостом имена файлов и работает без Node.js. Проверка
исходного кода через `check` в этот сервис не входит.

Источник `discovery/ruby: gh/ichinya/lekalo-ruby` также запускает
`lekalo-ruby-discovery` из PATH. Установите бинарник до создания блокировки.
Старая блокировка сохраняет ранее выбранный коммит до обновления.
