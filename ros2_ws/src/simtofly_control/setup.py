# Author: Sidharth Mohan Nair
# v0.1.0 (2026-12-24): first version
from setuptools import setup

package_name = 'simtofly_control'

setup(
    name=package_name,
    version='0.1.0',
    packages=[package_name],
    data_files=[
        ('share/ament_index/resource_index/packages', ['resource/' + package_name]),
        ('share/' + package_name, ['package.xml']),
    ],
    install_requires=['setuptools'],
    zip_safe=True,
    author='Sidharth Mohan Nair',
    description='Telemetry and takeoff examples for ArduPilot over DDS',
    license='MIT',
    entry_points={
        'console_scripts': [
            'telemetry_node = simtofly_control.telemetry_node:main',
            'takeoff_node = simtofly_control.takeoff_node:main',
        ],
    },
)
