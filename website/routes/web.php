<?php

use App\Http\Controllers\HomeController;
use Illuminate\Support\Facades\Route;

Route::get('/{locale?}', HomeController::class)
    ->whereIn('locale', array_keys(config('blackclaw.languages')))
    ->name('home');
