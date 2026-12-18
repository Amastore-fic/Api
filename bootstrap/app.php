<?php

use App\Http\Middleware\VerificarRol;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        apiPrefix: 'api/v1',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        // Uso en rutas: ->middleware('rol:vendedor') o 'rol:cliente,administrador'
        $middleware->alias([
            'rol' => VerificarRol::class,
        ]);

        // Detras del proxy con HTTPS del servidor: sin esto Laravel cree que todo llega
        // por http y con la IP del proxy. TRUSTED_PROXIES="*" confia en quien conecta
        // directo al contenedor (el proxy); tambien acepta una lista de IPs separadas por
        // coma. Vacia (desarrollo) no confia en nadie.
        $proxies = env('TRUSTED_PROXIES');
        if (is_string($proxies) && $proxies !== '') {
            $middleware->trustProxies(
                at: $proxies === '*' ? '*' : array_map('trim', explode(',', $proxies)),
            );
        }
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson(),
        );
    })->create();
