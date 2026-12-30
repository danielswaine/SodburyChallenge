# Sodbury Challenge App

Manages the Sodbury Challenge: teams, checkpoints, start times, live tracking, scoring, results and certificates.

It's a Rails 8.1 app on Ruby 3.4, with a Postgres database.

## Settings

The app reads these from environment variables, which `.env.example` describes:

- `TWILIO_APP_TOKEN`
- `GOOGLE_MAPS_APIKEY`
- `KORE_WEBHOOK_SECRET`

The certificates also need an image of the signature at `app/assets/images/signature.jpg`, which isn't in git.

## Tests

```bash
bundle exec rspec
```

The coverage report is saved in `coverage/index.html`.

## Deployment

To be confirmed.

## License

```
    Copyright (C) 2015  Joe Cridge, Daniel Swaine

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with this program.  If not, see <http://www.gnu.org/licenses/>.
```

See [LICENSE](https://raw.githubusercontent.com/danielswaine/SodburyChallenge/master/LICENSE).
