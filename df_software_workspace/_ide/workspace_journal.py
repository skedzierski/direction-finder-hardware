# 2025-10-28T21:53:58.041575800
import vitis

client = vitis.create_client()
client.set_workspace(path="df_software_workspace")

platform = client.get_component(name="df_plat")
status = platform.build()

comp = client.get_component(name="fft_app")
comp.build()

status = platform.build()

comp.build()

