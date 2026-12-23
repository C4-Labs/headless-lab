"""O site es não tem capturas próprias: publica as imagens *.en.* também no build es."""
from pathlib import Path

from mkdocs.plugins import event_priority
from mkdocs.structure.files import File


@event_priority(-100)  # depois do i18n, que descarta os arquivos *.en.*
def on_files(files, config):
    if config.theme["language"] == "es":
        for img in sorted(Path(config.docs_dir, "img").glob("*.en.*")):
            path = f"img/{img.name}"
            if files.get_file_from_path(path) is None:
                files.append(File(path, config.docs_dir, config.site_dir, config.use_directory_urls))
    return files
