FROM ghcr.io/scientificcomputing/fenics-gmsh:2024-05-30

# 1. On passe en root pour installer et configurer
USER root

# 2. CRUCIAL : On crée l'utilisateur 'fenics' qui manque dans cette image
# On lui donne l'ID 1000 pour faciliter la compatibilité avec WSL (Windows)
RUN groupadd --gid 1000 fenics \
    && useradd --uid 1000 --gid fenics --create-home --shell /bin/bash fenics

# 3. Installation des dépendances système (affichage, gl, etc.)
RUN apt-get update && \
    apt-get install -y xvfb libgl1-mesa-dri libglx-mesa0 libglu1-mesa mesa-utils git && \
    rm -rf /var/lib/apt/lists/*

# 4. Installation des libs Python (pandas, etc.)
RUN python3 -m pip install --upgrade pip && \
    pip3 install pandas imageio pyvista meshio h5py ipykernel

# 5. On définit 'fenics' comme l'utilisateur par défaut pour le lancement
# USER fenics
WORKDIR /home/fenics