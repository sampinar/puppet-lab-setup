#!/usr/bin/env bash
set -e

echo "--- submitting CSRs from agent1/agent2 ---"
vagrant ssh agent1 -c "sudo /opt/puppetlabs/bin/puppet agent -t --waitforcert 0" || true
vagrant ssh agent2 -c "sudo /opt/puppetlabs/bin/puppet agent -t --waitforcert 0" || true

echo "--- signing on master ---"
vagrant ssh puppet -c "sudo /opt/puppetlabs/bin/puppetserver ca sign --all"

echo "--- applying catalog on agent1/agent2 ---"
vagrant ssh agent1 -c "sudo /opt/puppetlabs/bin/puppet agent -t" || true
vagrant ssh agent2 -c "sudo /opt/puppetlabs/bin/puppet agent -t" || true
