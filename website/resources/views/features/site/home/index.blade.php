<x-site-layout.index :$locale :$direction :$languages>
    <main class="shell hero">
        <div class="hero-copy">
            <h1>{{ __('site.heading') }}</h1>
            <p>{{ __('site.description') }}</p>
            <nav aria-label="{{ __('site.project_links') }}" class="project-links">
                <a class="primary-link" href="https://github.com/mozrin/blackclaw/wiki">
                    {{ __('site.documentation') }}
                </a>
                <a class="secondary-link" href="https://github.com/mozrin/blackclaw">
                    {{ __('site.source') }}
                </a>
            </nav>
        </div>
        <div class="hero-mark" aria-hidden="true"></div>
    </main>
</x-site-layout.index>
