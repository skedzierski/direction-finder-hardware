import argparse
import ast
import csv
import math
from pathlib import Path

import matplotlib.pyplot as plt
import numpy as np


ANGLES = (0, 45, 90, 135, 180, 225, 270, 315)
CHANNELS = {
    "N": 1,
    "S": 3,
    "E": 2,
    "W": 4,
}
SAMPLES_PER_WINDOW = 4096
SAMPLE_SCALE = 1.0 / 32768.0
ENERGY_SCALE = 2.0**-20
SCRIPT_DIR = Path(__file__).resolve().parent
DEFAULT_RECORDING_DIR = SCRIPT_DIR.parents[1] / "usb3tx" / "rec1" / "Pliki_rec1"
DEFAULT_REFERENCE_DIR = SCRIPT_DIR / "energia"


def parse_reference(path):
    values = []
    with path.open(encoding="utf-8") as reference_file:
        for line_number, line in enumerate(reference_file, start=1):
            if not line.strip():
                continue
            try:
                value = ast.literal_eval(line.strip())
                if not isinstance(value, tuple) or len(value) != 1:
                    raise ValueError("expected a one-value tuple")
                energy = float(value[0])
            except (SyntaxError, ValueError, TypeError) as error:
                raise ValueError(f"{path}:{line_number}: invalid energy sample") from error
            if not math.isfinite(energy):
                raise ValueError(f"{path}:{line_number}: non-finite energy sample")
            values.append(energy)

    if not values:
        raise ValueError(f"{path}: no energy samples found")
    return np.asarray(values, dtype=np.float64)


def calculate_energy(path):
    samples = np.fromfile(path, dtype="<i2")
    if samples.size % 2:
        raise ValueError(f"{path}: incomplete I/Q sample at end of file")

    iq = samples.reshape(-1, 2).astype(np.float64) * SAMPLE_SCALE
    window_count = len(iq) // SAMPLES_PER_WINDOW
    if window_count == 0:
        raise ValueError(f"{path}: recording is shorter than one window")

    windows = iq[: window_count * SAMPLES_PER_WINDOW].reshape(
        window_count, SAMPLES_PER_WINDOW, 2
    )
    mean_square = np.mean(np.sum(windows * windows, axis=2), axis=1)
    return mean_square * ENERGY_SCALE


def write_measurements(output_path, measurements):
    with output_path.open("w", newline="", encoding="utf-8") as csv_file:
        writer = csv.writer(csv_file)
        writer.writerow(
            [
                "AzimuthDeg",
                "Channel",
                "Sample",
                "ComputedEnergyJ",
                "ReferenceEnergyJ",
                "DifferenceJ",
                "RelativeDifferencePercent",
            ]
        )
        for angle in ANGLES:
            for channel in CHANNELS:
                computed, reference = measurements[angle][channel]
                for sample, (computed_value, reference_value) in enumerate(
                    zip(computed, reference), start=1
                ):
                    relative_difference = (
                        (computed_value - reference_value) / reference_value * 100.0
                    )
                    writer.writerow(
                        [
                            angle,
                            channel,
                            sample,
                            f"{computed_value:.12e}",
                            f"{reference_value:.12e}",
                            f"{computed_value - reference_value:.12e}",
                            f"{relative_difference:.8f}",
                        ]
                    )


def plot_measurements(output_dir, measurements):
    for angle in ANGLES:
        figure, axes = plt.subplots(2, 2, figsize=(10, 8))
        for axis, channel in zip(axes.flat, ("N", "S", "E", "W")):
            computed, reference = measurements[angle][channel]
            time = np.linspace(0, 1, len(reference))
            axis.plot(time, reference, label="Energia obliczona na SoCu")
            axis.plot(time, computed, label="Energia obliczona na komputerze")
            axis.set_title(channel)
            axis.set_xlabel("t [s]")
            axis.set_ylabel("energia [J]")
            axis.grid(True)
            axis.legend()

        figure.tight_layout()
        stem = f"obj_at_deg{angle}_comparison"
        figure.savefig(output_dir / f"{stem}.png")
        figure.savefig(output_dir / f"{stem}.svg", format="svg")
        plt.close(figure)

        difference_figure, difference_axes = plt.subplots(2, 2, figsize=(10, 8))
        for axis, channel in zip(difference_axes.flat, ("N", "S", "E", "W")):
            computed, reference = measurements[angle][channel]
            time = np.linspace(0, 1, len(reference))
            difference = computed - reference
            axis.plot(time, difference, label="Computed - results/energia")
            axis.axhline(0, color="black", linestyle="--", linewidth=1)
            axis.set_title(channel)
            axis.set_xlabel("t [s]")
            axis.set_ylabel("Energy difference [J]")
            axis.grid(True)
            axis.legend()

        difference_figure.suptitle(f"Signal energy difference at {angle}°")
        difference_figure.tight_layout()
        difference_stem = f"obj_at_deg{angle}_difference"
        difference_figure.savefig(output_dir / f"{difference_stem}.png")
        difference_figure.savefig(
            output_dir / f"{difference_stem}.svg", format="svg"
        )
        plt.close(difference_figure)

def main():
    parser = argparse.ArgumentParser(
        description="Compute per-channel recording energy and compare with FPGA results."
    )
    parser.add_argument(
        "--recordings",
        type=Path,
        default=DEFAULT_RECORDING_DIR,
        help="directory containing the interleaved int16 recording files",
    )
    parser.add_argument(
        "--reference",
        type=Path,
        default=DEFAULT_REFERENCE_DIR,
        help="directory containing energia_{n,s,e,w}_obj_at_deg*.txt files",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=SCRIPT_DIR / "energy_comparison",
        help="directory for generated CSV and plots",
    )
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)

    measurements = {}
    summary_rows = []
    for angle in ANGLES:
        measurements[angle] = {}
        for channel, recording_channel in CHANNELS.items():
            recording_path = args.recordings / (
                f"{'Master' if recording_channel <= 2 else 'Slave'}_"
                f"RX{1 if recording_channel in (1, 3) else 2}_"
                f"deg{angle}_rec1_ch{recording_channel}_int16_0.bin"
            )
            reference_path = (
                args.reference / f"energia_{channel.lower()}_obj_at_deg{angle}.txt"
            )

            if not recording_path.is_file():
                raise FileNotFoundError(f"recording not found: {recording_path}")
            if not reference_path.is_file():
                raise FileNotFoundError(f"reference energy file not found: {reference_path}")

            computed = calculate_energy(recording_path)
            reference = parse_reference(reference_path)
            if len(computed) != len(reference):
                raise ValueError(
                    f"{recording_path} has {len(computed)} complete windows but "
                    f"{reference_path} has {len(reference)} samples"
                )
            measurements[angle][channel] = (computed, reference)

            relative_error = (computed - reference) / reference
            summary_rows.append(
                [
                    angle,
                    channel,
                    len(computed),
                    f"{np.mean(computed):.12e}",
                    f"{np.mean(reference):.12e}",
                    f"{np.mean(np.abs(relative_error)) * 100:.6f}",
                    f"{np.sqrt(np.mean((computed - reference) ** 2)):.12e}",
                ]
            )

    write_measurements(args.output / "energy_measurements.csv", measurements)
    with (args.output / "energy_summary.csv").open(
        "w", newline="", encoding="utf-8"
    ) as summary_file:
        writer = csv.writer(summary_file)
        writer.writerow(
            [
                "AzimuthDeg",
                "Channel",
                "WindowCount",
                "MeanComputedEnergyJ",
                "MeanReferenceEnergyJ",
                "MeanAbsoluteRelativeDifferencePercent",
                "RMSErrorJ",
            ]
        )
        writer.writerows(summary_rows)

    plot_measurements(args.output, measurements)
    print(f"Wrote energy comparison data and plots to {args.output}")


if __name__ == "__main__":
    main()
