---
name: chatgpt-image-to-game-art
description: Create, prepare, validate, and integrate original game artwork with ChatGPT ImageGen and GitHub when working on Oddlings. Use when adding portraits, icons, UI art, or other generated image assets to the iOS game.
---

# ChatGPT image-to-game-art workflow

## Purpose

Turn generated artwork into real, version-controlled game assets—not just preview images. Keep visual consistency, preserve source masters, verify binary integrity, wire the assets into the app, and prove that the result builds before merging.

## 1. Inspect the game before generating

1. Read the relevant SwiftUI view/model, asset catalog, naming conventions, and existing fallback behavior.
2. Identify the exact image contract: expected name, dimensions/aspect ratio, crop, transparency, rendering mode, and where the app loads it.
3. Reuse existing identifiers wherever possible. Avoid changing gameplay, save formats, or unrelated UI just to add art.
4. Decide whether the artwork should be one image, a sprite sheet, separate files, or layered assets. Do not assume a single flattened image can satisfy a layered/customization feature.

## 2. Generate original art with ImageGen

1. Write a prompt that specifies subject, camera/framing, art direction, lighting, background, palette, and consistency across the set.
2. For a family of portraits, generate a contact sheet with equal-sized cells and no gutters, labels, borders, or text. Keep each subject completely inside its cell.
3. Use ImageGen for original artwork. Do not copy protected game characters, logos, or another studio's distinctive art.
4. Inspect the returned image at full size. Reject distorted anatomy, clipped silhouettes, inconsistent lighting, unreadable details, or accidental text.
5. Keep the original generated sheet as a master; never overwrite it with cropped derivatives.

## 3. Crop and prepare production files

1. Crop each cell using exact pixel coordinates. For a 2×2 sheet, split at the exact horizontal and vertical midpoints only if the sheet has equal cells and no gutters.
2. Export each crop at the resolution and format the app needs. Keep a high-quality master (for example PNG) and a size-optimized runtime copy (for example JPEG for opaque portraits, PNG for transparency).
3. Use deterministic names that match the app contract, e.g. `portrait_dwarf-1`. Avoid spaces and ambiguous names.
4. Create an overview/contact sheet for human review and a README listing every file, dimensions, format, destination, and integration notes.
5. Record provenance: generated/original source, date, prompt summary, transformations, and any limitations.

## 4. Validate every binary before upload

For every exported file, record:
- exact byte length;
- image dimensions and format;
- SHA-256 checksum;
- successful decode/open in an image library;
- visual inspection of both the individual image and the contact sheet.

After any upload or encoding/decoding step, fetch the resulting content back from GitHub and validate it again. A successful API response is not proof that the bytes are correct.

### GitHub text-only upload fallback

If the available GitHub integration can write UTF-8 text files but cannot upload local binary files:

1. Prefer a supported binary upload route (Git LFS or a proper GitHub Git Data API blob upload) if available.
2. If no binary route is available and the app can reasonably embed a small, bounded art set, encode the optimized images as Base64 and store them in a dedicated Swift resource helper. Do not use this workaround for large textures, audio, video, atlases, or a growing content library.
3. Split long Base64 strings into manageable source-code string literals (e.g. 2–4 KB chunks) and concatenate them. Keep one dictionary key per image.
4. Decode with `Data(base64Encoded:)`, then construct the platform image (e.g. `UIImage(data:)`). Cache decoded images; do not decode on every SwiftUI body evaluation.
5. Keep a clear fallback to the existing asset/placeholder if decoding fails.
6. **Critical integrity check:** concatenate the stored Base64 chunks exactly as compiled, decode them, and compare the decoded byte length and SHA-256 against the local source file. Also check the JPEG/PNG signature and decode the image. Never infer correctness from a similar Base64 character count.
7. For each file, maintain a validation table with expected and retrieved byte lengths and checksums. Stop if any mismatch exists.

Embedding images in Swift is a constrained workaround, not the preferred long-term asset pipeline. Move to normal `.imageset` resources or a binary asset pipeline when the art set grows.

## 5. Integrate with minimal code changes

1. Put image data in the correct asset/resource location or the dedicated resource helper.
2. Make the existing image-loading path prefer the new art, while preserving the previous fallback.
3. Keep stable IDs and save-game compatibility. New art should not invalidate existing player selections.
4. Do not silently remove old assets that may still be referenced by saves or older content.
5. Keep cosmetic art cosmetic: do not accidentally change stats, rewards, balance, monetization, or progression.
6. Add tests for identifier lookup, missing/corrupt image fallback, and persistence where applicable.

## 6. Verify in GitHub and on-device

1. Commit to a feature branch, not directly to `main`.
2. Inspect the commit diff and fetch the changed source back from GitHub.
3. Run all relevant CI jobs: asset/art validation, rules/core tests, platform build, and iOS simulator build.
4. Treat `in_progress` as not green. Require every required job to finish with `success`; investigate any failure and rerun after fixes.
5. Open the actual iPhone simulator/TestFlight build and inspect the art at the real rendered size, including selected/unselected states, clipping, scaling, and dark/light or background contrast as applicable.
6. Update the PR with the exact scope, asset provenance, tests, known limitations, and screenshots/contact sheet.
7. Merge only when all required checks are green and the PR head SHA is unchanged from the SHA that was tested. Verify the merge commit and `main` afterward.

## 7. Oddlings portrait pilot notes

The first pilot used a generated 2×2 fantasy portrait sheet: two dwarf portraits and two elf portraits. The four crops were optimized as opaque JPEGs and embedded in `App/Avatar/AvatarPortraits.swift` in a private helper. `PortraitView` tries the embedded image first, then the existing asset catalog image, then the visual placeholder.

The pilot is intentionally limited to portraits. It does **not** create finished hair, armor, headwear, emblem, or background layers. Those require a separate layered-art specification and integration pass. Keep unused legacy portrait IDs intact until references are audited.

## Definition of done

- [ ] Art inspected and approved at target size
- [ ] Original master and provenance retained
- [ ] Local files and GitHub-retrieved bytes match by exact length and SHA-256
- [ ] Runtime decoder and fallback tested
- [ ] Existing IDs/save compatibility preserved
- [ ] Required CI jobs all completed successfully
- [ ] iPhone simulator/TestFlight visual check completed
- [ ] PR merged only after the tested head SHA is confirmed
- [ ] Main branch and merge commit verified
