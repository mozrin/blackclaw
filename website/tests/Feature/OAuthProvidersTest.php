<?php

use Laravel\Socialite\Facades\Socialite;
use SocialiteProviders\GitHub\Provider as GitHubProvider;
use SocialiteProviders\Google\Provider as GoogleProvider;
use SocialiteProviders\Line\Provider as LineProvider;

it('constructs a stateful provider authorization redirect offline', function (
    string $slug,
    string $providerClass,
    string $endpoint,
): void {
    $callback = "https://blackclaw.example/api/auth/{$slug}/callback";
    config(["services.{$slug}" => [
        'client_id' => 'fixture-id',
        'client_secret' => 'fixture-secret',
        'redirect' => $callback,
    ]]);

    $session = app('session')->driver();
    app('request')->setLaravelSession($session);
    $provider = Socialite::driver($slug);
    expect($provider)->toBeInstanceOf($providerClass);

    $target = $provider->redirect()->getTargetUrl();
    $parts = parse_url($target);
    parse_str($parts['query'], $query);

    expect("{$parts['scheme']}://{$parts['host']}{$parts['path']}")->toBe($endpoint)
        ->and($query['client_id'])->toBe('fixture-id')
        ->and($query['redirect_uri'])->toBe($callback)
        ->and($query['response_type'])->toBe('code')
        ->and($query['state'])->not->toBeEmpty()->toBe($session->get('state'))
        ->and($query)->not->toHaveKey('client_secret');
})->with([
    'google' => ['google', GoogleProvider::class, 'https://accounts.google.com/o/oauth2/auth'],
    'line' => ['line', LineProvider::class, 'https://access.line.me/oauth2/v2.1/authorize'],
    'github' => ['github', GitHubProvider::class, 'https://github.com/login/oauth/authorize'],
]);

it('keeps provider endpoints inactive in the scaffold', function (string $slug): void {
    $this->get("/api/auth/{$slug}/callback")->assertNotFound();
})->with(['google', 'line', 'github']);
