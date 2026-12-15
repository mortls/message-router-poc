# Inteligentny router wiadomości

PoC przyjmuje zgłoszenia po polsku lub angielsku, wybiera dział za pomocą lokalnego modelu językowego i przekazuje zgłoszenie do skrzynki testowej.

## Uruchomienie

Na komputerze z działającym Dockerem i Docker Compose 2.30 lub nowszym uruchom w katalogu projektu:

```bash
docker compose up -d
```

Przy pierwszym uruchomieniu potrzebny jest internet do pobrania obrazów, zależności i modelu Qwen3 4B Instruct (`qwen3:4b-instruct-2507-q4_K_M`, ok. 2,5 GB). Compose uruchamia API po przygotowaniu modelu i sprawdzeniu gotowości Mailpit. Przed zakończeniem polecenia sprawdza też, czy API odpowiada. Wagi modelu zostają w wolumenie `ollama-models`. Model działa na CPU i pierwsza odpowiedź może potrwać dłużej ze względu na ładowanie wag do pamięci.

- [Swagger UI](http://127.0.0.1:18000/api/v1/docs) i [schemat OpenAPI](http://127.0.0.1:18000/api/v1/openapi.json)
- [Skrzynka testowa Mailpit](http://127.0.0.1:8025)

## Przykładowe zgłoszenie

```bash
curl --fail-with-body http://127.0.0.1:18000/api/v1/messages \
  -H 'Content-Type: application/json' \
  -d '{"email":"jan.nowak@example.com","message":"Nie działa drukarka w dziekanacie"}'
```

Oczekiwana odpowiedź HTTP `200`:

```json
{"recipient":"help-desk@example.com"}
```

Otwórz wiadomość w Mailpit. Pole `To` powinno wskazywać `help-desk@example.com`, nagłówek `Reply-To` powinien zawierać `jan.nowak@example.com`, a treść powinna odpowiadać polu `message`.

## Architektura i reguły routingu

[Diagram architektury](docs/architektura.svg) · [Diagram sekwencji UML — zgłoszenie awarii drukarki](docs/awaria-drukarki.svg)

Oba pliki SVG można otworzyć bezpośrednio w przeglądarce, również offline.

![Połączenia między klientem, API, Ollamą i Mailpit](docs/architektura.svg)

FastAPI waliduje adres nadawcy i treść. Agent przesyła do lokalnego Ollama wyłącznie treść zgłoszenia wraz z definicją funkcji `send_email`. Model wybiera odbiorcę, zwracając jedno wywołanie funkcji. API sprawdza nazwę funkcji, argumenty i odbiorcę na liście oraz wykonuje wysyłkę przez SMTP do Mailpit. Treść i `Reply-To` pochodzą z żądania HTTP. API zwraca `200` po akceptacji wiadomości przez SMTP, `422` przy niepoprawnym żądaniu oraz `502` przy błędzie klasyfikacji lub wysyłki.

Nazwy działów częściowo się pokrywają, dlatego PoC stosuje następujący podział:

| Adres odbiorcy | Przeznaczenie | Przykład |
| --- | --- | --- |
| `human-resources@example.com` | Rekrutacja, onboarding, szkolenia | Chcę przesłać CV. |
| `help-desk@example.com` | Wsparcie pojedynczego użytkownika | Nie działa mi komputer. |
| `it@example.com` | Infrastruktura, awarie usług, bezpieczeństwo IT | Firmowy serwer pocztowy nie działa. |
| `kadry@example.com` | Urlopy, płace, umowy i dokumentacja pracownicza | Chcę zgłosić urlop na jutro. |
| `other@example.com` | Zgłoszenia bez pasującego działu | Kiedy otwiera się biblioteka miejska? |

API i panel Mailpit są dostępne na interfejsie lokalnym. Ich porty na hoście można zmienić zmiennymi `API_PORT` i `MAILPIT_PORT`. Ollama i port SMTP pozostają w sieci Compose. Swagger UI korzysta z zasobów dołączonych do obrazu API.

### Wybór technologii agenta AI

Agent korzysta z natywnego mechanizmu wywoływania funkcji (ang. *function calling*) w Ollamie. HTTPX obsługuje komunikację z modelem, a Pydantic sprawdza strukturę wywołania i zgodność odbiorcy z listą dozwolonych adresów.

Do obsługi zgłoszenia wystarcza jedna decyzja modelu i jedno narzędzie, `send_email`. Bezpośrednia integracja z Ollamą ogranicza liczbę zależności i pozwala prześledzić w kodzie API, kiedy dochodzi do wysyłki. Model wybiera wyłącznie odbiorcę, dzięki czemu aplikacja zachowuje oryginalną treść zgłoszenia i adres nadawcy w nagłówku `Reply-To`.

