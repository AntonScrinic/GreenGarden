"""Optional demo data, sent through the real API. Start the server first."""
import argparse
import json
from datetime import datetime, timedelta, timezone
from urllib.error import HTTPError
from urllib.request import Request, urlopen


def main():
    parser = argparse.ArgumentParser(description='Демо-данные GreenGarden через HTTP')
    parser.add_argument('--url', default='http://localhost:8080')
    parser.add_argument('--email', default='demo@garden.test')
    parser.add_argument('--password', default='garden123')
    args = parser.parse_args()
    token = None

    def call(method, path, body=None):
        request = Request(args.url.rstrip('/') + path, method=method,
                          data=None if body is None else json.dumps(body).encode(),
                          headers={'Content-Type': 'application/json',
                                   **({'Authorization': 'Bearer ' + token} if token else {})})
        with urlopen(request, timeout=10) as response:
            return json.load(response)

    try:
        session = call('POST', '/auth/register', {'email': args.email, 'password': args.password, 'name': 'Демо-сад'})
    except HTTPError as error:
        if error.code != 409:
            raise
        session = call('POST', '/auth/login', {'email': args.email, 'password': args.password})
    token = session['token']
    if call('GET', '/plants?limit=1')['total']:
        print('У аккаунта уже есть растения. Данные не изменены.')
        return
    plants = [
        ('Монстера', 'Monstera deliciosa', 7), ('Алоэ', 'Aloe vera', 14),
        ('Фикус', 'Ficus elastica', 5), ('Орхидея', 'Phalaenopsis', 10),
        ('Спатифиллум', 'Spathiphyllum', 4), ('Сансевиерия', 'Dracaena trifasciata', 14),
        ('Хлорофитум', 'Chlorophytum comosum', 7), ('Замиокулькас', 'Zamioculcas zamiifolia', 14),
        ('Пилея', 'Pilea peperomioides', 6), ('Пеперомия', 'Peperomia obtusifolia', 8),
        ('Калатея', 'Goeppertia orbifolia', 4), ('Драцена', 'Dracaena marginata', 9),
        ('Бегония', 'Begonia rex', 5), ('Антуриум', 'Anthurium andraeanum', 6),
        ('Плющ', 'Hedera helix', 5), ('Сциндапсус', 'Epipremnum aureum', 7),
        ('Хойя', 'Hoya carnosa', 10), ('Крассула', 'Crassula ovata', 14),
        ('Эхеверия', 'Echeveria elegans', 14), ('Хавортия', 'Haworthia fasciata', 14),
        ('Аспидистра', 'Aspidistra elatior', 10), ('Фиалка', 'Saintpaulia', 5),
        ('Филодендрон', 'Philodendron hederaceum', 7), ('Нефролепис', 'Nephrolepis exaltata', 3),
    ]
    now = datetime.now(timezone.utc)
    for index, (name, species, interval) in enumerate(plants):
        plant = call('POST', '/plants', {'name': name, 'species': species, 'wateringIntervalDays': interval})
        # Six realistic records per journal; some plants are due for watering.
        for week in range(6):
            date = now - timedelta(days=(index % 3) * interval + week * interval)
            call('POST', '/watering-logs', {'plantId': plant['id'], 'date': date.isoformat(),
                                          'note': 'Проверена почва, выполнен полив'})
        call('POST', '/reminders', {'plantId': plant['id'], 'type': 'watering',
                                   'dueDate': (now + timedelta(days=index % 7)).isoformat(), 'isDone': False})
    print(f'Созданы 24 растения, журналы и напоминания. Вход: {args.email}')


if __name__ == '__main__':
    main()
