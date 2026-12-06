import argparse
from pathlib import Path

import matplotlib.pyplot as plt
import numpy as np


ANGLES = (0, 45, 90, 135, 180, 225, 270, 315)


def read_execution_times(path):
    try:
        execution_times = np.loadtxt(path, dtype=float)
    except ValueError as error:
        raise ValueError(f"{path}: invalid timing data") from error

    if execution_times.ndim != 1 or execution_times.size == 0:
        raise ValueError(f"{path}: expected one timing value per line")
    if not np.all(np.isfinite(execution_times)):
        raise ValueError(f"{path}: timing data contains non-finite values")

    return execution_times


def plot_all(directory, data):
    fig, axes = plt.subplots(nrows=4, ncols=2, figsize=(12, 16))

    for angle, axis in zip(ANGLES, axes.flat):
        execution_times = data[angle]
        axis.plot(np.arange(1, execution_times.size + 1), execution_times)
        axis.set_title(f"{angle}°")
        axis.set_xlabel("Sample")
        axis.set_ylabel("Computation time [ms]")
        axis.grid(True, linestyle="--", alpha=0.7)

    fig.tight_layout()
    output_path = directory / "computation_time.svg"
    fig.savefig(output_path)
    return output_path


def plot_histogram(directory, data):
    all_execution_times = np.concatenate([data[angle] for angle in ANGLES])

    fig, axis = plt.subplots(figsize=(10, 6))
    axis.hist(all_execution_times, bins="auto", edgecolor="black")
    axis.set_title("Computation time distribution (all signals)")
    axis.set_xlabel("Computation time [ms]")
    axis.set_ylabel("Count")
    axis.grid(True, axis="y", linestyle="--", alpha=0.7)
    fig.tight_layout()

    output_path = directory / "computation_time_histogram.svg"
    fig.savefig(output_path)
    return output_path


def main():
    parser = argparse.ArgumentParser(
        description="Plot computation times from obj_at_deg*_perf.txt files."
    )
    parser.add_argument(
        "directory",
        nargs="?",
        type=Path,
        default=Path(__file__).parent / "azymut",
        help="directory containing the timing files (default: hardware/azymut)",
    )
    args = parser.parse_args()

    if not args.directory.is_dir():
        parser.error(f"not a directory: {args.directory}")

    data = {}
    for angle in ANGLES:
        path = args.directory / f"obj_at_deg{angle}_perf.txt"
        if not path.is_file():
            parser.error(f"missing input file: {path}")
        try:
            data[angle] = read_execution_times(path)
        except ValueError as error:
            parser.error(str(error))

    print(f"Saved {plot_all(args.directory, data)}")
    print(f"Saved {plot_histogram(args.directory, data)}")

    plt.show()


if __name__ == "__main__":
    main()
