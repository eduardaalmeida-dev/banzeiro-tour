<?php

namespace Tests\Feature;

use App\Models\CatalogMedia;
use App\Models\Trail;
use App\Models\User;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Str;
use Symfony\Component\Process\Process;
use Tests\TestCase;

class CatalogConcurrentCoverTest extends TestCase
{
    public function test_simultaneous_replays_bind_one_file_and_increment_the_item_once(): void
    {
        $directory = storage_path('framework/testing/cover-concurrency-'.Str::uuid());
        File::ensureDirectoryExists($directory);
        File::put($directory.'/database.sqlite', '');
        config(['database.connections.sqlite.database' => $directory.'/database.sqlite']);
        DB::purge('sqlite');
        $workers = [];
        try {
            $this->artisan('migrate', ['--force' => true])->assertSuccessful();
            $owner = User::factory()->create(['profile_type' => 'guia']);
            $item = Trail::factory()->for($owner)->create();
            $token = $owner->createToken('concurrency-test')->plainTextToken;
            $mediaUuid = (string) Str::uuid();
            $image = UploadedFile::fake()->image('cover.png');
            File::copy($image->getPathname(), $directory.'/cover.png');
            $worker = <<<'PHP'
                require 'vendor/autoload.php';
                $input = json_decode(stream_get_contents(STDIN), true, 512, JSON_THROW_ON_ERROR);
                $app = require 'bootstrap/app.php';
                $app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();
                config([
                    'database.default' => 'sqlite',
                    'database.connections.sqlite.database' => $input['directory'].'/database.sqlite',
                    'database.connections.sqlite.url' => null,
                    'filesystems.disks.local.root' => $input['directory'].'/media',
                    'cache.default' => 'array', 'session.driver' => 'array', 'logging.default' => 'null',
                ]);
                Illuminate\Support\Facades\DB::purge('sqlite');
                touch($input['directory'].'/ready-'.$input['index']);
                $deadline = microtime(true) + 20;
                while (!file_exists($input['directory'].'/start')) {
                    if (microtime(true) > $deadline) { throw new RuntimeException('Barrier timeout'); }
                    usleep(1000);
                }
                $file = new Illuminate\Http\UploadedFile($input['directory'].'/cover.png', 'cover.png', 'image/png', UPLOAD_ERR_OK, true);
                $request = Illuminate\Http\Request::create($input['path'], 'POST', [
                    'client_uuid' => $input['media_uuid'], 'role' => 'cover', 'item_version' => 1,
                ], [], ['file' => $file], [
                    'HTTP_AUTHORIZATION' => 'Bearer '.$input['token'], 'HTTP_ACCEPT' => 'application/json',
                ]);
                $response = $app->make(Illuminate\Contracts\Http\Kernel::class)->handle($request);
                echo json_encode(['status' => $response->getStatusCode(), 'body' => json_decode($response->getContent(), true)]);
                PHP;
            foreach ([1, 2] as $index) {
                $process = new Process([PHP_BINARY, '-r', $worker], base_path(), ['APP_ENV' => 'testing'], json_encode([
                    'directory' => $directory, 'index' => $index, 'token' => $token,
                    'media_uuid' => $mediaUuid, 'path' => "/api/me/catalog/trails/{$item->client_uuid}/media",
                ], JSON_THROW_ON_ERROR), 30);
                $process->start();
                $workers[] = $process;
            }
            $deadline = microtime(true) + 20;
            while (! File::exists($directory.'/ready-1') || ! File::exists($directory.'/ready-2')) {
                if (microtime(true) >= $deadline) {
                    $this->fail('Workers did not reach the barrier.');
                }
                usleep(1000);
            }
            File::put($directory.'/start', '');
            $responses = [];
            foreach ($workers as $process) {
                $process->wait();
                $this->assertTrue($process->isSuccessful(), $process->getErrorOutput());
                $responses[] = json_decode($process->getOutput(), true, 512, JSON_THROW_ON_ERROR);
            }
            $statuses = array_column($responses, 'status');
            sort($statuses);
            $this->assertSame([200, 201], $statuses, json_encode($responses));
            $this->assertSame($responses[0]['body']['id'], $responses[1]['body']['id']);
            $this->assertSame(2, $item->fresh()->version);
            $this->assertSame(1, CatalogMedia::query()->count());
            $this->assertCount(1, File::allFiles($directory.'/media'));
        } finally {
            foreach ($workers as $process) {
                if ($process->isRunning()) {
                    $process->stop();
                }
            }
            DB::disconnect('sqlite');
            File::deleteDirectory($directory);
        }
    }
}
