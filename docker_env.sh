#!/bin/bash
# Author:      Thomas Lavigne
# Affiliation: Laboratoire de Mécanique des Solides, CNRS
# Funding:     ANR ROSALY
#
# --- Clone or Enter Repository ---
#
REPO_DIR="dolfin_mech"
if [ -d "$REPO_DIR" ]; then
    echo "Directory '$REPO_DIR' already exists." #Entering it..."
    cd "$REPO_DIR"
else
    echo "Cloning dolfin_mech repository..."
    git clone git@github.com:mgenet/dolfin_mech.git
    cd "$REPO_DIR"
fi
# ** CRITICAL: Get the absolute path of the Git repo on your Host machine to link with Docker **
# => Required for "Live Editing" volume mount
HOST_REPO_PATH=$(pwd)
#
# Create the environment and Docker image for dolfin_mech library
#
# --- Variables --- 
IMAGE_NAME=dolfin_mech
TAG=dev_v2019_legacy
FULL_IMAGE="${IMAGE_NAME}:${TAG}"
DOCKERFILE_PATH="./Dockerfile.dolfin_mech"
CONTAINER_SRC_PATH="/home/fenics/dolfin_mech_src"
#
# The build context is the current directory (set by the .bat file's 'cd')
TARGET_DIR="." 
#
echo "Starting Docker image build for ${FULL_IMAGE}..."
#
# --- Define the parameterized Dockerfile content using a single document ---
cat <<'EODF' > "${DOCKERFILE_PATH}"
# Base image from FEniCS Legacy Project
FROM ghcr.io/scientificcomputing/fenics-gmsh:2024-05-30
#
# Install system dependencies (for plotting/GUI/utility)
RUN apt-get update && \
    apt-get install -y xvfb libgl1-mesa-dri libglx-mesa0 libglu1-mesa mesa-utils && \
    python3 -m pip install --upgrade pip
#
# Other standard Python packages used by common demos/post-processing
RUN pip3 install pandas imageio pyvista meshio h5py && \
    rm -rf /var/lib/apt/lists/*
EODF
#
# --- Inject custom package installation if the flag is set ---
#
echo "Custom package flag is set. Injecting custom package install steps."
#  
cat <<'EOC' >> "${DOCKERFILE_PATH}"
#
# --- Custom Package Installation ---
# 1. Copy source to a FIXED location
COPY . CONTAINER_SRC_PATH_PLACEHOLDER
WORKDIR CONTAINER_SRC_PATH_PLACEHOLDER
#
# 2. Install in Editable mode pointing to this fixed location
RUN pip3 install -e .
#
# --- End Custom Package Installation ---
EOC
# --- Add Final Configuration and Replace Placeholder ---
cat <<'EODF_FINAL' >> "${DOCKERFILE_PATH}"
#
# Final image configuration
WORKDIR /home/fenics
EODF_FINAL
#
# Replace the placeholders with the actual variables
sed -i "s|CONTAINER_SRC_PATH_PLACEHOLDER|${CONTAINER_SRC_PATH}|g" "${DOCKERFILE_PATH}"

# --- Build the Docker image ---
echo "Building Docker image ${FULL_IMAGE} from ${DOCKERFILE_PATH}"
#
# Build command: -f specifies the Dockerfile, . specifies the build context
if docker build -f "${DOCKERFILE_PATH}" -t "${FULL_IMAGE}" .; then
    echo "Docker build successful."
else
    echo "ERROR: Docker build failed. Review the output above." >&2
    # Clean up Dockerfile on failure
    rm -f "${DOCKERFILE_PATH}"
    exit 1
fi
#
# --- Cleanup ---
rm -f "${DOCKERFILE_PATH}"
#
# --- Add Alias to .bashrc ---
#
ALIAS_NAME="dolfin_mech"
# EXPLANATION OF THE ALIAS COMMAND:
# -v \$(pwd):/home/fenics/shared             -> Mounts wherever you are currently standing to 'shared' (for running scripts)
# -v ${HOST_REPO_PATH}:${CONTAINER_SRC_PATH} -> Mounts your Git Repo to the library folder (for editing setup.py/source)
ALIAS_CMD="alias ${ALIAS_NAME}='docker run -it --rm -v \$(pwd):/home/fenics/shared -v ${HOST_REPO_PATH}:${CONTAINER_SRC_PATH} -w /home/fenics/shared ${FULL_IMAGE} bash'"
#
# Detect correct bashrc/aliases file
if [ -f "${HOME}/.bash_aliases" ]; then
    TARGET_FILE="${HOME}/.bash_aliases"
else
    TARGET_FILE="${HOME}/.bashrc"
fi
#
echo "Configuring alias in ${TARGET_FILE}..."
#
if grep -q "alias ${ALIAS_NAME}=" "${TARGET_FILE}"; then
    echo "Notice: Alias '${ALIAS_NAME}' already exists. Please remove it manually if you want to update the path."
else
    # Append safely
    printf "\n# dolfin_mech (Live Edit Mode)\n%s\n" "${ALIAS_CMD}" >> "${TARGET_FILE}"
    echo "Alias added."
fi
#
echo "--------------------------------------------------------"
echo "Build Complete with Live-Editing Enabled!"
echo "1. The library is installed at: ${CONTAINER_SRC_PATH}"
echo "2. Your local folder ${HOST_REPO_PATH} is mounted there."
echo ""
echo "Please run:  source ${TARGET_FILE}"
echo "Please verify good binding computing python3 -c \"import dolfin_mech; print(dolfin_mech.__file__)\", should start with the ${CONTAINER_SRC_PATH}"
echo "--------------------------------------------------------"