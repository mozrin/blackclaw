<?php

namespace App\Http\Controllers;

use Illuminate\Contracts\View\View;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\App;

final class HomeController
{
    public function __invoke(Request $request, ?string $locale = null): View
    {
        $languages = config('blackclaw.languages');
        $resolvedLocale = $locale ?? $request->session()->get('locale', config('app.locale'));

        if (! isset($languages[$resolvedLocale])) {
            $resolvedLocale = config('app.fallback_locale');
        }

        if ($locale !== null) {
            $request->session()->put('locale', $locale);
        }

        App::setLocale($resolvedLocale);

        return view('features.site.home.index', [
            'locale' => $resolvedLocale,
            'languages' => $languages,
            'direction' => $languages[$resolvedLocale]['direction'],
        ]);
    }
}
