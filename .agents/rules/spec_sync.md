---
trigger: always_on
description: Keep prep404_features_and_specifications.md updated whenever features or app code change.
---

## Prep404 Specification Sync Rule

Whenever any feature is added, modified, updated, or removed in the app (Flutter `lib/`, Admin `admin/`, or Server `server/`), you MUST update `prep404_features_and_specifications.md` at the project root with the latest information:

1. **Keep Accurate**: Update relevant sections (feature list, routes, models, design tokens, architecture diagrams).
2. **Bold Important Sections**: Ensure critical headers, key mechanics, and important requirements remain bold.
3. **Change Tracking**: If applicable, record major modifications in the document so it remains the living single source of truth for the app.
