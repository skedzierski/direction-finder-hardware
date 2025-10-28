# 2025-10-28T15:44:57.864905
import vitis

client = vitis.create_client()
client.set_workspace(path="df_software_workspace")

platform = client.get_component(name="df_plat")
status = platform.update_hw(hw_design = "$COMPONENT_LOCATION/../../direction_finder/system_wrapper.xsa")

status = platform.build()

status = platform.build()

comp = client.get_component(name="fft_app")
comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.update_hw(hw_design = "$COMPONENT_LOCATION/../../direction_finder/system_wrapper.xsa")

status = platform.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

domain = platform.get_domain(name="zynq_fsbl")

status = domain.set_config(option = "proc", param = "proc_extra_compiler_flags", value = " -g -Wall -Wextra -fno-tree-loop-distribute-patterns -DDEBUG")

status = platform.build()

status = comp.clean()

status = platform.build()

vitis.dispose()

