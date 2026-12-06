import argparse
import ast
from pathlib import Path

import matplotlib.pyplot as plt
import numpy as np


ANGLE_GROUPS = (
    (0, 45, 90, 135),
    (180, 225, 270, 315),
)

FILE_NAMES = ("a)", "b)", "c)", "d)")


def read_azimuths(path):
    azimuths = []
    with path.open() as data_file:
        for line_number, line in enumerate(data_file, start=1):
            if not line.strip():
                continue
            try:
                values = ast.literal_eval(line)
                azimuths.append(float(values[0]))
            except (SyntaxError, ValueError, TypeError, IndexError) as error:
                raise ValueError(f"{path}:{line_number}: invalid azimuth data") from error
    if not azimuths:
        raise ValueError(f"{path}: no azimuth data found")
    return azimuths


def plot_group(directory, angles, data):
    fig, axes = plt.subplots(nrows=2, ncols=2, figsize=(12, 8))
    i = 0
    for angle, axis in zip(angles, axes.flat):
        azimuths = data[angle]
        time = np.linspace(0, 1, len(azimuths))
        axis.plot(time, azimuths)
        axis.axhline(y=90, color="g", linestyle="-")
        axis.axhline(y=180, color="m", linestyle="-")
        axis.axhline(y=270, color="y", linestyle="-")
        axis.axhline(y=360, color="b", linestyle="-")
        axis.set_title(FILE_NAMES[i])
        axis.set_xlabel("Czas [t]")
        axis.set_ylabel("Azymut [°]")
        axis.grid(True, linestyle="--", alpha=0.7)
        axis.set_ylim(0, 400)
        axis.set_xlim(0, 1)

        cardinal_axis = axis.twinx()
        cardinal_axis.set_yticks([0, 90, 180, 270, 360])
        cardinal_axis.set_yticklabels(["N", "E", "S", "W", "N"])
        cardinal_axis.set_ylim(0, 400)
        cardinal_axis.set_xlim(0, 1)
        i += 1

    fig.tight_layout()

    output_path = directory / f"azimuth_{angles[0]}-{angles[-1]}.svg"
    fig.savefig(output_path)
    plt.close(fig)
    return output_path


def main():
    parser = argparse.ArgumentParser(
        description="Plot azimuth measurements from obj_at_deg*.txt files."
    )
    parser.add_argument("directory", type=Path, help="directory containing the data files")
    args = parser.parse_args()

    if not args.directory.is_dir():
        parser.error(f"not a directory: {args.directory}")

    data = {}
    for angle in ANGLE_GROUPS[0] + ANGLE_GROUPS[1]:
        path = args.directory / f"obj_at_deg{angle}.txt"
        if not path.is_file():
            parser.error(f"missing input file: {path}")
        try:
            data[angle] = read_azimuths(path)
        except ValueError as error:
            parser.error(str(error))

    for angles in ANGLE_GROUPS:
        print(f"Saved {plot_group(args.directory, angles, data)}")


if __name__ == "__main__":
    main()
