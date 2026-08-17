<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Menu extends Model
{
    use SoftDeletes;

    protected $fillable = [
        'parent_id',
        'company_id',
        'workspace_id',
        'code',
        'title',
        'path',
        'route',
        'component',
        'icon',
        'module',
        'permission_code',
        'sort_order',
        'level',
        'visible',
        'enabled',
        'metadata',
        'created_by',
        'updated_by',
    ];

    protected $casts = [
        'visible' => 'boolean',
        'enabled' => 'boolean',
        'metadata' => 'array',
    ];

    public function parent(): BelongsTo
    {
        return $this->belongsTo(
            self::class,
            'parent_id',
        );
    }

    public function children(): HasMany
    {
        return $this->hasMany(
            self::class,
            'parent_id',
        )->orderBy('sort_order');
    }
}
