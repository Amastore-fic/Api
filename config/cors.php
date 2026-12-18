<?php

// CORS: que paginas (origenes) pueden llamar a la API desde el navegador.
//
// La API usa tokens Bearer, no cookies, por eso supports_credentials va en false.
// En desarrollo se deja "*" (tienda en :5173 y panel en :5174). En produccion
// CORS_ALLOWED_ORIGINS lleva el origen de la web (la tienda y el panel comparten
// dominio), por ejemplo: https://tienda.ejemplo.com
// Se aceptan varios separados por coma.

return [

    'paths' => ['api/*'],

    'allowed_methods' => ['*'],

    'allowed_origins' => array_values(array_filter(array_map(
        'trim',
        explode(',', (string) env('CORS_ALLOWED_ORIGINS', '*')),
    ))),

    'allowed_origins_patterns' => [],

    'allowed_headers' => ['*'],

    'exposed_headers' => [],

    'max_age' => 0,

    'supports_credentials' => false,

];
