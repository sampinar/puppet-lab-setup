# Puppet lab: 1 puppetserver + 2 agents on AlmaLinux 9
# Usage: vagrant up
# Requires: VirtualBox, Vagrant, vagrant-hostmanager plugin (installed automatically below if missing)

VAGRANTFILE_API_VERSION = "2"

NODES = {
  "puppet"  => { ip: "192.168.56.10", cpus: 2, mem: 3072, role: "master" },
  "agent1"  => { ip: "192.168.56.11", cpus: 1, mem: 1536, role: "agent"  },
  "agent2"  => { ip: "192.168.56.12", cpus: 1, mem: 1536, role: "agent"  },
}

BOX = "almalinux/9"

# Auto-install hostmanager plugin so /etc/hosts is kept in sync across all VMs
unless Vagrant.has_plugin?("vagrant-hostmanager")
  raise "Please run: vagrant plugin install vagrant-hostmanager"
end

Vagrant.configure(VAGRANTFILE_API_VERSION) do |config|
  # After the last VM (agent2) finishes coming up, bootstrap the cert exchange:
  #   1. each agent's first "puppet agent -t" just submits a CSR and exits non-zero
  #      (no signed cert yet) — that's expected, not a failure
  #   2. sign everything waiting on the master
  #   3. run each agent again so it actually pulls and applies its catalog
  config.trigger.after :up, only_on: "agent2" do |trigger|
    trigger.name = "Puppet cert bootstrap"
    trigger.info = "Submitting agent CSRs and signing them on the master..."
    trigger.run = { path: "scripts/puppet-cert-bootstrap.sh" }
  end

  config.hostmanager.enabled = true
  config.hostmanager.manage_host = false
  config.hostmanager.manage_guest = true
  config.hostmanager.ignore_private_ip = false
  config.hostmanager.include_offline = true

  NODES.each do |name, opts|
    config.vm.define name do |node|
      node.vm.box = BOX
      node.vm.hostname = "#{name}.puppet.lab"
      node.vm.network "private_network", ip: opts[:ip]

      node.vm.provider "virtualbox" do |vb|
        vb.name = name
        vb.cpus = opts[:cpus]
        vb.memory = opts[:mem]
      end

      # Swap first — the AlmaLinux minimal box ships with none, and dnf transactions
      # against EPEL + the puppet repo can spike memory enough to get OOM-killed on
      # a 1-2GB lab VM.
      node.vm.provision "shell", inline: <<-SHELL
        set -e
        if [ ! -f /swapfile ]; then
          fallocate -l 1G /swapfile
          chmod 600 /swapfile
          mkswap /swapfile
          swapon /swapfile
          echo '/swapfile none swap sw 0 0' >> /etc/fstab
        fi
      SHELL

      # Common bootstrap
      node.vm.provision "shell", inline: <<-SHELL
        set -e
        dnf install -y epel-release
        dnf install -y https://yum.puppet.com/puppet8-release-el-9.noarch.rpm
        dnf makecache
      SHELL

      if opts[:role] == "master"
        node.vm.provision "shell", inline: <<-SHELL
          set -e
          dnf install -y puppetserver
          # Give the JVM a sane heap for a lab box (default assumes way more RAM than we have)
          sed -i 's/JAVA_ARGS=.*/JAVA_ARGS="-Xms512m -Xmx1g"/' /etc/sysconfig/puppetserver
          systemctl enable --now puppetserver
          echo "puppetserver installed and started"
        SHELL
      else
        node.vm.provision "shell", inline: <<-SHELL
          set -e
          dnf install -y puppet-agent
          /opt/puppetlabs/bin/puppet config set server puppet.puppet.lab --section main
          echo "puppet-agent installed, pointed at puppet.puppet.lab"
        SHELL
      end
    end
  end
end
