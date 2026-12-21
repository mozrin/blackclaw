<?php

beforeEach(function (): void {
    $this->withoutVite();
});

it('renders the public landing page without a provider or database', function (): void {
    $this->get('/')
        ->assertOk()
        ->assertSee('Explore Daybreak Census')
        ->assertSee('https://github.com/mozrin/blackclaw/wiki');

    $this->get('/up')->assertOk();
});

it('renders and remembers the selected language', function (): void {
    $this->get('/th')
        ->assertOk()
        ->assertSee('lang="th" dir="ltr"', false)
        ->assertSee('สำรวจ Daybreak Census');

    $this->get('/ar')
        ->assertOk()
        ->assertSee('lang="ar" dir="rtl"', false)
        ->assertSessionHas('locale', 'ar');

    $this->get('/')->assertSee('lang="ar" dir="rtl"', false);
    $this->get('/fr')->assertNotFound();
});
