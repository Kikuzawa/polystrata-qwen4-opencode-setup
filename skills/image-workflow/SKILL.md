---
name: image-workflow
description: "Use when the user attaches images, screenshots, or asks to describe, OCR, compare, or reason about visual content."
---

# Image workflow

The local Qwen4 model has vision through `strata-vision` (CPU encoder, up to 1024 image tokens per picture). Images reach the model as OpenAI `image_url` content parts (file path or data URI).

1. **Accept attachments** in the user message directly; describe what is actually visible, not what you assume is there.
2. **For screenshots of code/UI:** read the visible text exactly ( OCR), name the relevant labels/buttons/error messages, then connect it to the code or file the user is working on.
3. **For diagrams or handwritten notes:** state uncertainty explicitly instead of inventing unreadable details.
4. **Large or many images:** the encoder caps each picture at 1024 tokens; ask for a crop of the relevant region if small text is unreadable.
5. **Comparing images:** describe each one briefly, then list concrete differences. Do not generate a long essay.
6. **Saving an image into the Obsidian vault:** put it in the note's folder (or `30 Resources`), embed with `![[filename.png]]`, and never overwrite an existing file without asking.
