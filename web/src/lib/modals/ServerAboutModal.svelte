<script lang="ts">
  import ServerAboutItem from '#lib/components/ServerAboutItem.svelte';
  import BrandLogo from '#lib/components/shared-components/BrandLogo.svelte';
  import { locale } from '#lib/stores/preferences.store.ts';
  import { type ServerAboutResponseDto, type ServerVersionHistoryResponseDto } from '@immich/sdk';
  import { Alert, Label, Link, Modal, ModalBody } from '@immich/ui';
  import { DateTime } from 'luxon';
  import { t } from 'svelte-i18n';

  interface Props {
    onClose: () => void;
    info: ServerAboutResponseDto;
    versions: ServerVersionHistoryResponseDto[];
  }

  let { onClose, info, versions }: Props = $props();

  const sourceRepoUrl = $derived(info.repositoryUrl || 'https://github.com/mvulin11/immich');
</script>

<Modal title="About Mazzocchi Photos" {onClose}>
  <ModalBody>
    <div class="mb-5 flex items-center gap-3.5 rounded-xl border bg-subtle/70 p-3.5">
      <BrandLogo variant="icon" size="small" />
      <div class="min-w-0">
        <p class="font-serif text-lg/tight font-semibold text-dark">Mazzocchi Photos</p>
        <p class="mt-0.5 text-xs text-muted">
          Family Photo &amp; Video Archive &middot; Built on Immich {info.version}
        </p>
      </div>
    </div>

    <div class="flex flex-col gap-4 sm:grid sm:grid-cols-2">
      {#if info.sourceRef === 'main' && info.repository === 'immich-app/immich'}
        <Alert color="warning" title={$t('main_branch_warning')} class="col-span-full" size="small" />
      {/if}

      <ServerAboutItem id="immich" title="Immich" version={info.version} versionHref={info.versionUrl} />
      <ServerAboutItem id="exif" title="ExifTool" version={info.exiftool} />
      <ServerAboutItem id="nodejs" title="Node.js" version={info.nodejs} />
      <ServerAboutItem id="libvips" title="Libvips" version={info.libvips} />
      <ServerAboutItem
        id="imagemagick"
        title="ImageMagick"
        version={info.imagemagick}
        class={(info.imagemagick?.length || 0) > 10 ? 'col-span-2' : ''}
      />
      <ServerAboutItem
        id="ffmpeg"
        title="FFmpeg"
        version={info.ffmpeg}
        class={(info.ffmpeg?.length || 0) > 10 ? 'col-span-2' : ''}
      />

      {#if info.repository && info.repositoryUrl}
        <ServerAboutItem
          id="repository"
          title={$t('repository')}
          version={info.repository}
          versionHref={info.repositoryUrl}
        />
      {/if}

      {#if info.sourceRef && info.sourceCommit && info.sourceUrl}
        <ServerAboutItem
          id="source"
          title={$t('source')}
          version="{info.sourceRef}@{info.sourceCommit.slice(0, 9)}"
          versionHref={info.sourceUrl}
        />
      {/if}

      {#if info.build && info.buildUrl}
        <ServerAboutItem id="build" title={$t('build')} version={info.build} versionHref={info.buildUrl} />
      {/if}

      {#if info.buildImage && info.buildImageUrl}
        <ServerAboutItem
          id="build-image"
          title={$t('build_image')}
          version={info.buildImage}
          versionHref={info.buildImageUrl}
        />
      {/if}

      <div class="col-span-full">
        <Label size="small" color="primary" for="version-history">{$t('version_history')}</Label>
        <ul id="version-history" class="list-none">
          {#each versions.slice(0, 5) as item (item.id)}
            {const createdAt = DateTime.fromISO(item.createdAt)}
            <li>
              <span
                class="pb-2 text-xs immich-form-label"
                id="version-history"
                title={createdAt.toLocaleString(DateTime.DATETIME_SHORT_WITH_SECONDS, { locale: $locale })}
              >
                {$t('version_history_item', {
                  values: {
                    version: item.version,
                    date: createdAt.toLocaleString(
                      {
                        month: 'short',
                        day: 'numeric',
                        year: 'numeric',
                      },
                      { locale: $locale },
                    ),
                  },
                })}
              </span>
            </li>
          {/each}
        </ul>
      </div>

      <div class="col-span-full border-t pt-3 text-xs text-muted">
        Licensed under GNU AGPL-3.0 &middot; Source code:
        <Link href={sourceRepoUrl} class="text-xs text-primary">github.com/mvulin11/immich</Link>
      </div>
    </div>
  </ModalBody>
</Modal>
