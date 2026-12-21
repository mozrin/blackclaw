@props(['locale', 'direction', 'languages'])

<!doctype html>
<html lang="{{ $locale }}" dir="{{ $direction }}">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="description" content="{{ __('site.description') }}">
    <title>Blackclaw</title>
    <link rel="icon" type="image/png" href="{{ Vite::asset('../assets/logo.png') }}">
    @vite(['resources/css/website/website.css', 'resources/ts/website/website.ts'])
</head>
<body>
    <header class="site-header">
        <div class="shell header-content">
            <a class="brand" href="{{ route('home') }}">Blackclaw</a>
            <div class="preferences">
                <details class="languages" data-language-menu>
                    <summary aria-label="{{ __('site.language') }}">
                        <span aria-hidden="true">{{ $languages[$locale]['flag'] }}</span>
                        <span>{{ $languages[$locale]['name'] }}</span>
                    </summary>
                    <ul>
                        @foreach ($languages as $tag => $language)
                            <li>
                                <a href="{{ route('home', ['locale' => $tag]) }}" lang="{{ $tag }}"
                                    hreflang="{{ $tag }}" dir="{{ $language['direction'] }}"
                                    @if ($tag === $locale) aria-current="page" @endif>
                                    <span aria-hidden="true">{{ $language['flag'] }}</span>
                                    {{ $language['name'] }}
                                </a>
                            </li>
                        @endforeach
                    </ul>
                </details>
                <button type="button" class="theme-toggle" data-theme-toggle hidden
                    aria-label="{{ __('site.theme_dark') }}"
                    data-light-label="{{ __('site.theme_light') }}"
                    data-dark-label="{{ __('site.theme_dark') }}">
                    <span aria-hidden="true">◐</span>
                </button>
            </div>
        </div>
    </header>

    {{ $slot }}
</body>
</html>
