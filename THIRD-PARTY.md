# Third-party code

| File | Origin | License |
| --- | --- | --- |
| `out/overlay/mount-android.sh` | LuneOS [meta-smartphone](https://github.com/Herrie82/meta-smartphone/tree/2f999b23cd31cc2307550eb66258f4ad770c8138/meta-android/recipes-core/android-system), ported there from [droidian/lxc-android](https://github.com/droidian/lxc-android) (Halium Project and contributors, Droidian Project) | GPL-3.0-only (LuneOS recipe); upstream is GPL-2.0-or-later |
| `out/overlay/start-android-hals.sh` | Same LuneOS recipe | GPL-3.0-only |
| `kbuild/sysvipc-kmi-preserve.patch` | [meta-smartphone pull request 3](https://github.com/Herrie82/meta-smartphone/pull/3) by codepoet80 | A change to the Linux kernel: GPL-2.0-only (`LICENSES/GPL-2.0.txt`) |
| `out/radio-patches/libgbinder-radio.patch` | Changes to [libgbinder-radio](https://github.com/mer-hybris/libgbinder-radio) 1.6.1 | BSD, as in that project's `LICENSE` |
| `out/radio-patches/ofono-binder-plugin.patch` | Changes to [ofono-binder-plugin](https://github.com/mer-hybris/ofono-binder-plugin) 1.1.25 | GPL-2.0, as in that project (`LICENSES/GPL-2.0.txt`) |

These two scripts may differ from the upstream versions; they were taken from a Pixel 7
LuneOS bring-up in December 2026.

Everything else is GPL-3.0-only (see `LICENSE`).
