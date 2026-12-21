type Theme = 'light' | 'dark';

const preferenceKey = 'blackclaw.theme';
const button = document.querySelector<HTMLButtonElement>('[data-theme-toggle]');
const systemTheme = window.matchMedia('(prefers-color-scheme: dark)');

function readPreference(): Theme | null {
    try {
        const preference = localStorage.getItem(preferenceKey);

        if (preference === 'light' || preference === 'dark') {
            return preference;
        }
    } catch {
        // The page still follows the device preference if storage is blocked.
    }

    return null;
}

function updateTheme(control: HTMLButtonElement, preference: Theme | null): void {
    const isDark = preference === 'dark' || (preference === null && systemTheme.matches);
    const label = isDark ? control.dataset.lightLabel : control.dataset.darkLabel;

    if (preference === null) {
        delete document.documentElement.dataset.theme;
    } else {
        document.documentElement.dataset.theme = preference;
    }

    if (label) {
        control.setAttribute('aria-label', label);
        control.title = label;
    }
}

if (button) {
    let preference = readPreference();
    updateTheme(button, preference);
    button.hidden = false;

    button.addEventListener('click', () => {
        const activeTheme = preference ?? (systemTheme.matches ? 'dark' : 'light');
        preference = activeTheme === 'dark' ? 'light' : 'dark';
        updateTheme(button, preference);

        try {
            localStorage.setItem(preferenceKey, preference);
        } catch {
            // Keep the current-page setting if persistence is unavailable.
        }
    });

    systemTheme.addEventListener('change', () => updateTheme(button, preference));
}

const languageMenu = document.querySelector<HTMLDetailsElement>('[data-language-menu]');

languageMenu?.addEventListener('keydown', (event) => {
    if (event.key === 'Escape' && languageMenu.open) {
        languageMenu.open = false;
        languageMenu.querySelector('summary')?.focus();
    }
});
