<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('menus', function (Blueprint $table) {
            $table->id();

            $table->foreignId('parent_id')
                ->nullable()
                ->constrained('menus')
                ->nullOnDelete();

            $table->unsignedBigInteger('company_id')->nullable();
            $table->unsignedBigInteger('workspace_id')->nullable();

            $table->string('code', 100);
            $table->string('title', 200);

            $table->string('path', 500)->nullable();
            $table->string('route', 500)->nullable();
            $table->string('component', 500)->nullable();
            $table->string('icon', 100)->nullable();

            $table->string('module', 100)->nullable();
            $table->string('permission_code', 150)->nullable();

            $table->unsignedInteger('sort_order')->default(0);
            $table->unsignedInteger('level')->default(0);

            $table->boolean('visible')->default(true);
            $table->boolean('enabled')->default(true);

            $table->json('metadata')->nullable();

            $table->unsignedBigInteger('created_by')->nullable();
            $table->unsignedBigInteger('updated_by')->nullable();

            $table->timestamps();
            $table->softDeletes();

            $table->index('parent_id');
            $table->index('company_id');
            $table->index('workspace_id');
            $table->index('module');
            $table->index('permission_code');

            $table->index([
                'parent_id',
                'sort_order',
            ]);

            $table->unique([
                'company_id',
                'code',
            ]);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('menus');
    }
};
