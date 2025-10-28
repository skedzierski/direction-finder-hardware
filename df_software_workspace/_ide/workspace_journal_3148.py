# 2025-10-28T18:54:09.509618200
import vitis

client = vitis.create_client()
client.set_workspace(path="df_software_workspace")

platform = client.get_component(name="df_plat")
status = platform.build()

status = platform.build()

vitis.dispose()

