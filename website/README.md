# Blackclaw website

A Laravel 13 scaffold for the public Blackclaw website. The landing page uses
Blade for HTML, plain CSS for styling, and TypeScript for the theme control
and keyboard dismissal of the language menu. Laravel serves the Vite build.
The scaffold runs with file-backed sessions and cache. It needs no database
or external services.

## Run the scaffold

From the repository root, use Docker with PHP 8.4.27 or newer in the 8.4
series, or PHP 8.5.12 or newer in the 8.5 series. The asset build uses Node 24.
Keep the checkout's root `assets/` directory available to Vite for the
Blackclaw logo.

```sh
test -f website/.env || (umask 077 && cp website/.env.example website/.env)

docker run --rm --user "$(id -u):$(id -g)" -e COMPOSER_HOME=/tmp/composer \
  -v "$PWD/website:/app" -w /app composer:2 composer install

docker run --rm --user "$(id -u):$(id -g)" -e npm_config_cache=/tmp/npm \
  -v "$PWD:/workspace" -w /workspace/website node:24 \
  sh -ec 'npm ci && npm run typecheck && npm run build'
```

For a fresh local `.env`, generate its application key once.

```sh
docker run --rm --user "$(id -u):$(id -g)" \
  -v "$PWD/website:/app" -w /app php:8.4-cli php artisan key:generate
```

Start Laravel's development HTTP server on port 8000 inside its Docker network.

```sh
docker run --rm --name blackclaw-website --user "$(id -u):$(id -g)" \
  -v "$PWD/website:/app" -w /app php:8.4-cli \
  php artisan serve --host=0.0.0.0 --port=8000
```

From another terminal, check the running app in its container.

```sh
docker exec blackclaw-website curl --fail --silent http://127.0.0.1:8000/up
```

The landing page is at `/`. It supports English, Thai, and Arabic, with
English as the fallback and a right-to-left layout for Arabic. During
development, rebuild assets with `npm run build` after changing CSS or
TypeScript. `npm run watch` is an opt-in build watcher.

## OAuth scaffold

Laravel registers the three SocialiteProviders adapters in
[`AppServiceProvider`](app/Providers/AppServiceProvider.php). Configuration
comes from [`config/services.php`](config/services.php). The public
[`.env.example`](.env.example) leaves all OAuth settings blank.

| Adapter | Environment variables | Callback path reserved for later |
| --- | --- | --- |
| Google | `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, `GOOGLE_REDIRECT_URI` | `/api/auth/google/callback` |
| LINE | `LINE_CLIENT_ID`, `LINE_CLIENT_SECRET`, `LINE_REDIRECT_URI` | `/api/auth/line/callback` |
| GitHub | `GITHUB_CLIENT_ID`, `GITHUB_CLIENT_SECRET`, `GITHUB_REDIRECT_URI` | `/api/auth/github/callback` |

Sign-in and callback routes are deferred along with account policy, provider
registrations, GitHub secrets, and deployment. Before enabling LINE sign-in,
verify the ID token independently or use the provider's authenticated profile
API for the selected flow. The current LINE adapter can decode an ID token
without authenticating its claims.

## Checks

```sh
docker run --rm --user "$(id -u):$(id -g)" -e COMPOSER_HOME=/tmp/composer \
  -v "$PWD/website:/app" -w /app composer:2 composer test
```

The feature tests cover the landing page, health route, and locale selection.
They verify that Socialite resolves each adapter and that each offline
authorization redirect uses the expected provider endpoint, callback URL, and
session state. Real provider sign-in is outside the scaffold.

See [Laravel’s Vite guide](https://laravel.com/docs/13.x/vite) and the
[SocialiteProviders setup guide](https://socialiteproviders.com/usage/).
