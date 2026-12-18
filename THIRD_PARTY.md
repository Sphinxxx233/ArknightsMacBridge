# Third-party components

ArknightsMacBridge is an independent project. Its starting point was the author's [MAA contribution](https://github.com/MaaAssistantArknights/MaaAssistantArknights/pull/19664) at commit `b1dafd3`. The bridge is licensed under [AGPL-3.0-only](LICENSE). Download [the complete bridge source and build scripts](https://github.com/Sphinxxx233/ArknightsMacBridge).

- [MaaFramework v6.1.0-rc.1](https://github.com/MaaXYZ/MaaFramework/tree/v6.1.0-rc.1) by MaaXYZ contributors provides the dynamically linked MaaMacOSControlUnit, MaaControlUnit and MaaUtils libraries. The [MaaUtils submodule](https://github.com/MaaXYZ/MaaUtils/tree/a069aac39078e4d0312bfcffc55060ddf384fd74) has a [separate source archive](https://github.com/MaaXYZ/MaaUtils/archive/a069aac39078e4d0312bfcffc55060ddf384fd74.tar.gz). These libraries are covered by the GNU Lesser General Public License v3. [Source archive](https://github.com/MaaXYZ/MaaFramework/archive/refs/tags/v6.1.0-rc.1.tar.gz) · [Build instructions and workflows](https://github.com/MaaXYZ/MaaFramework/tree/v6.1.0-rc.1/.github/workflows).
- [OpenCV 4.12.0](https://github.com/opencv/opencv/tree/4.12.0) is dynamically linked for pixel conversion. The binary ships with the above MaaFramework release. Headers and license notices come from [MaaDeps v3.0.2](https://github.com/MaaXYZ/MaaDeps/tree/v3.0.2). See the packaged OpenCV notices, including its Apache 2.0 license.
- The app includes these notices and the AGPL v3, LGPL v3 and GPL v3 texts in `Contents/Resources/Licenses`. The libraries in `Contents/Frameworks` can be replaced with compatible modified versions. Re-sign changed libraries and the containing app locally before use. You may modify the library portions and reverse engineer the combined work for debugging those modifications.
- MAA and Arknights are installed separately. Their names and interface elements belong to their respective owners. The demo is a cropped recording of the MAA interface. It is provided for illustration and is excluded from the bridge source license.

To fetch the corresponding library source, including the pinned submodules, run the following commands. The bridge build does not require this checkout.

```sh
git clone --branch v6.1.0-rc.1 --depth 1 https://github.com/MaaXYZ/MaaFramework.git
git -C MaaFramework submodule update --init --recursive
```
