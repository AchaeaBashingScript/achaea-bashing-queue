# Achaea Bashing Queue

Adds the `qemistry` queueing system to [Bashing](https://github.com/AchaeaBashingScript/Bashing). It dispatches attacks, shield breaks, and retreats through the shared queue adapter and cancels Bashing-owned entries when needed.

## Setup

1. Install Bashing and [Achaea QeMistry Integration](https://github.com/keneanung/achaea-qemistry-integration).
2. Run `muddler` from this repository to build `build/achaea-bashing-queue.mpackage`.
3. Install that archive in Mudlet's Module Manager.
4. Select the queueing system with `kconfig bashing system qemistry`.
