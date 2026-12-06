`timescale 1ns/1ps

module tb_mdio_slave;

// DUT signals
logic reset;
logic mdc;
wire mdio;
logic [4:0] dev_addr;
wire [4:0] reg_addr;
wire reg_read;
wire reg_write;
wire [15:0] reg_dout;
logic [15:0] reg_din;

// Testbench control
logic mdio_drive;
logic mdio_value;
assign mdio = mdio_drive ? mdio_value : 1'bz;

// DUT instantiation
mdio_slave dut (
    .reset(reset),
    .mdc(mdc),
    .mdio(mdio),
    .dev_addr(dev_addr),
    .reg_addr(reg_addr),
    .reg_read(reg_read),
    .reg_write(reg_write),
    .reg_dout(reg_dout),
    .reg_din(reg_din)
);

// Clock generation
initial begin
    mdc = 0;
    forever #5 mdc = ~mdc;
end

// Helper tasks
task drive_mdio(input bit value);
    mdio_drive = 1;
    mdio_value = value;
endtask

task release_mdio();
    mdio_drive = 0;
endtask

task send_bit(input bit value);
    @(negedge mdc);
    drive_mdio(value);
    @(posedge mdc);
    #1;
endtask

task send_preamble();
    repeat(32) send_bit(1'b1);
endtask

task send_start();
    send_bit(1'b0);
    send_bit(1'b1);
endtask

task send_opcode(input [1:0] opcode);
    send_bit(opcode[1]);
    send_bit(opcode[0]);
endtask

task send_phy_addr(input [4:0] addr);
    for (int i = 4; i >= 0; i--) send_bit(addr[i]);
endtask

task send_reg_addr(input [4:0] addr);
    for (int i = 4; i >= 0; i--) send_bit(addr[i]);
endtask

task send_data(input [15:0] data);
    for (int i = 15; i >= 0; i--) send_bit(data[i]);
endtask

task read_data();
    logic [15:0] data;
    data = 16'h0000;
    for (int i = 15; i >= 0; i--) begin
        @(negedge mdc);
        release_mdio();
        @(posedge mdc);
        #1;
        data[i] = mdio;
    end
endtask

task reset_dut();
    @(negedge mdc);
    reset = 1;
    mdio_drive = 0;
    @(posedge mdc);
    #1;
    @(negedge mdc);
    reset = 0;
endtask

// Helper to wait for DUT to settle after frame
task wait_settle();
    @(negedge mdc);
    #1;
endtask

// Test cases
initial begin
    // Initialize
    reset = 0;
    mdio_drive = 0;
    dev_addr = 5'b00001;
    reg_din = 16'h0000;
    
    // [REQ_RESET] reset_active
    reset_dut();
    #1;
    if (reg_addr !== 5'b0 || reg_read !== 0 || reg_write !== 0 || reg_dout !== 16'h0)
        $fatal(1, "[REQ_RESET] reset_active: Outputs not cleared");
    
    // [REQ_RESET] reset_active_mdio_high
    drive_mdio(1'b1);
    reset_dut();
    #1;
    if (reg_addr !== 5'b0 || reg_read !== 0 || reg_write !== 0)
        $fatal(1, "[REQ_RESET] reset_active_mdio_high: Outputs not cleared");
    
    // [REQ_RESET] reset_active_mdio_low
    drive_mdio(1'b0);
    reset_dut();
    #1;
    if (reg_addr !== 5'b0 || reg_read !== 0 || reg_write !== 0)
        $fatal(1, "[REQ_RESET] reset_active_mdio_low: Outputs not cleared");
    
    // [REQ_PREAMBLE_DETECTION] preamble_start
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00000);
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_PREAMBLE_DETECTION] preamble_start: Read not asserted");
    
    // [REQ_PREAMBLE_DETECTION] preamble_ones
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00001);
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_PREAMBLE_DETECTION] preamble_ones: Read not asserted");
    
    // [REQ_PREAMBLE_DETECTION] start_bit_zero
    reset_dut();
    send_preamble();
    send_bit(1'b0);
    send_bit(1'b1);
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00010);
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_PREAMBLE_DETECTION] start_bit_zero: Read not asserted");
    
    // [REQ_PREAMBLE_DETECTION] start_bit_one
    reset_dut();
    send_preamble();
    send_bit(1'b0);
    send_bit(1'b1);
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00011);
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_PREAMBLE_DETECTION] start_bit_one: Read not asserted");
    
    // [REQ_PREAMBLE_DETECTION] opcode_first_bit
    reset_dut();
    send_preamble();
    send_start();
    send_bit(1'b1);
    send_bit(1'b0);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00100);
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_PREAMBLE_DETECTION] opcode_first_bit: Read not asserted");
    
    // [REQ_PREAMBLE_DETECTION] opcode_second_bit
    reset_dut();
    send_preamble();
    send_start();
    send_bit(1'b1);
    send_bit(1'b0);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00101);
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_PREAMBLE_DETECTION] opcode_second_bit: Read not asserted");
    
    // [REQ_PREAMBLE_DETECTION] preamble_complete
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00110);
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_PREAMBLE_DETECTION] preamble_complete: Read not asserted");
    
    // [REQ_PREAMBLE_DETECTION] interrupted_preamble
    reset_dut();
    repeat(20) send_bit(1'b1);
    send_bit(1'b0);
    repeat(12) send_bit(1'b1);
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00111);
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_PREAMBLE_DETECTION] interrupted_preamble: Read not asserted");
    
    // [REQ_PREAMBLE_DETECTION] invalid_second_start_bit
    reset_dut();
    send_preamble();
    send_bit(1'b0);
    send_bit(1'b0);
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01000);
    wait_settle();
    if (reg_read !== 0)
        $fatal(1, "[REQ_PREAMBLE_DETECTION] invalid_second_start_bit: Read asserted");
    
    // [REQ_PREAMBLE_DETECTION] write_opcode_first_bit
    reset_dut();
    send_preamble();
    send_start();
    send_bit(1'b0);
    send_bit(1'b1);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01001);
    send_data(16'h1234);
    wait_settle();
    if (reg_write !== 1)
        $fatal(1, "[REQ_PREAMBLE_DETECTION] write_opcode_first_bit: Write not asserted");
    
    // [REQ_PREAMBLE_DETECTION] write_opcode_second_bit
    reset_dut();
    send_preamble();
    send_start();
    send_bit(1'b0);
    send_bit(1'b1);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01010);
    send_data(16'h5678);
    wait_settle();
    if (reg_write !== 1)
        $fatal(1, "[REQ_PREAMBLE_DETECTION] write_opcode_second_bit: Write not asserted");
    
    // [REQ_PREAMBLE_DETECTION] invalid_read_opcode
    reset_dut();
    send_preamble();
    send_start();
    send_bit(1'b1);
    send_bit(1'b1);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01011);
    wait_settle();
    if (reg_read !== 0 || reg_write !== 0)
        $fatal(1, "[REQ_PREAMBLE_DETECTION] invalid_read_opcode: Control signals asserted");
    
    // [REQ_PREAMBLE_DETECTION] invalid_write_opcode
    reset_dut();
    send_preamble();
    send_start();
    send_bit(1'b0);
    send_bit(1'b0);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01100);
    wait_settle();
    if (reg_read !== 0 || reg_write !== 0)
        $fatal(1, "[REQ_PREAMBLE_DETECTION] invalid_write_opcode: Control signals asserted");
    
    // [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(5'b10101);
    send_reg_addr(5'b01101);
    wait_settle();
    if (reg_addr !== 5'b01101)
        $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift: Register address mismatch");
    
    // [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift_zero
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(5'b00000);
    send_reg_addr(5'b01110);
    wait_settle();
    if (reg_addr !== 5'b01110)
        $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift_zero: Register address mismatch");
    
    // [REQ_PHY_ADDRESS_CAPTURE] phy_addr_capture_start
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01111);
    wait_settle();
    if (reg_addr !== 5'b01111)
        $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] phy_addr_capture_start: Register address mismatch");
    
    // [REQ_PHY_ADDRESS_CAPTURE] read_address_mismatch
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(5'b11111);
    send_reg_addr(5'b10000);
    wait_settle();
    if (reg_read !== 0)
        $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] read_address_mismatch: Read asserted");
    
    // [REQ_PHY_ADDRESS_CAPTURE] read_address_match
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b10001);
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] read_address_match: Read not asserted");
    
    // [REQ_PHY_ADDRESS_CAPTURE] write_address_mismatch
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(5'b11111);
    send_reg_addr(5'b10010);
    send_data(16'h0000);
    wait_settle();
    if (reg_write !== 0)
        $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] write_address_mismatch: Write asserted");
    
    // [REQ_PHY_ADDRESS_CAPTURE] write_address_match
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b10011);
    send_data(16'h0000);
    wait_settle();
    if (reg_write !== 1)
        $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] write_address_match: Write not asserted");
    
    // [REQ_PHY_ADDRESS_CAPTURE] write_phy_capture_start
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b10100);
    send_data(16'h0000);
    wait_settle();
    if (reg_addr !== 5'b10100)
        $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] write_phy_capture_start: Register address mismatch");
    
    // [REQ_REG_ADDRESS_CAPTURE] reg_addr_shift
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b10101);
    wait_settle();
    if (reg_addr !== 5'b10101)
        $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] reg_addr_shift: Register address mismatch");
    
    // [REQ_REG_ADDRESS_CAPTURE] reg_addr_shift_zero
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00000);
    wait_settle();
    if (reg_addr !== 5'b00000)
        $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] reg_addr_shift_zero: Register address mismatch");
    
    // [REQ_REG_ADDRESS_CAPTURE] reg_addr_capture_start
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b10110);
    wait_settle();
    if (reg_addr !== 5'b10110)
        $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] reg_addr_capture_start: Register address mismatch");
    
    // [REQ_REG_ADDRESS_CAPTURE] write_reg_addr_capture_start
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b10111);
    send_data(16'h0000);
    wait_settle();
    if (reg_addr !== 5'b10111)
        $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] write_reg_addr_capture_start: Register address mismatch");
    
    // [REQ_REG_ADDRESS_CAPTURE] read_register_minimum
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00000);
    wait_settle();
    if (reg_addr !== 5'b00000)
        $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] read_register_minimum: Register address mismatch");
    
    // [REQ_REG_ADDRESS_CAPTURE] read_register_intermediate
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01111);
    wait_settle();
    if (reg_addr !== 5'b01111)
        $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] read_register_intermediate: Register address mismatch");
    
    // [REQ_REG_ADDRESS_CAPTURE] read_register_maximum
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b11111);
    wait_settle();
    if (reg_addr !== 5'b11111)
        $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] read_register_maximum: Register address mismatch");
    
    // [REQ_REG_ADDRESS_CAPTURE] write_register_minimum
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00000);
    send_data(16'h0000);
    wait_settle();
    if (reg_addr !== 5'b00000)
        $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] write_register_minimum: Register address mismatch");
    
    // [REQ_REG_ADDRESS_CAPTURE] write_register_intermediate
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01111);
    send_data(16'h0000);
    wait_settle();
    if (reg_addr !== 5'b01111)
        $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] write_register_intermediate: Register address mismatch");
    
    // [REQ_REG_ADDRESS_CAPTURE] write_register_maximum
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b11111);
    send_data(16'h0000);
    wait_settle();
    if (reg_addr !== 5'b11111)
        $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] write_register_maximum: Register address mismatch");
    
    // [REQ_READ_OPERATION] read_opcode_second_bit
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00000);
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_READ_OPERATION] read_opcode_second_bit: Read not asserted");
    
    // [REQ_READ_OPERATION] read_turnaround_high
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00001);
    send_bit(1'b1);
    send_bit(1'b1);
    reg_din = 16'hAAAA;
    read_data();
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_READ_OPERATION] read_turnaround_high: Read not asserted");
    
    // [REQ_READ_OPERATION] read_turnaround_invalid
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00010);
    send_bit(1'b0);
    send_bit(1'b0);
    wait_settle();
    if (reg_read !== 0)
        $fatal(1, "[REQ_READ_OPERATION] read_turnaround_invalid: Read asserted");
    
    // [REQ_READ_OPERATION] read_turnaround_drive_zero
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00011);
    send_bit(1'b1);
    send_bit(1'b1);
    reg_din = 16'h0000;
    read_data();
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_READ_OPERATION] read_turnaround_drive_zero: Read not asserted");
    
    // [REQ_READ_OPERATION] read_load_zero
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00100);
    send_bit(1'b1);
    send_bit(1'b1);
    reg_din = 16'h0000;
    read_data();
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_READ_OPERATION] read_load_zero: Read not asserted");
    
    // [REQ_READ_OPERATION] read_load_ones
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00101);
    send_bit(1'b1);
    send_bit(1'b1);
    reg_din = 16'hFFFF;
    read_data();
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_READ_OPERATION] read_load_ones: Read not asserted");
    
    // [REQ_READ_OPERATION] read_load_mixed
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00110);
    send_bit(1'b1);
    send_bit(1'b1);
    reg_din = 16'hA5A5;
    read_data();
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_READ_OPERATION] read_load_mixed: Read not asserted");
    
    // [REQ_READ_OPERATION] read_data_bit_one
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00111);
    send_bit(1'b1);
    send_bit(1'b1);
    reg_din = 16'h8000;
    read_data();
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_READ_OPERATION] read_data_bit_one: Read not asserted");
    
    // [REQ_READ_OPERATION] read_data_bit_zero
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01000);
    send_bit(1'b1);
    send_bit(1'b1);
    reg_din = 16'h0000;
    read_data();
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_READ_OPERATION] read_data_bit_zero: Read not asserted");
    
    // [REQ_READ_OPERATION] read_signal_asserted
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01001);
    send_bit(1'b1);
    send_bit(1'b1);
    reg_din = 16'h1234;
    read_data();
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_READ_OPERATION] read_signal_asserted: Read not asserted");
    
    // [REQ_READ_OPERATION] read_completion
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01010);
    send_bit(1'b1);
    send_bit(1'b1);
    reg_din = 16'hABCD;
    read_data();
    wait_settle();
    if (reg_read !== 0)
        $fatal(1, "[REQ_READ_OPERATION] read_completion: Read still asserted");
    
    // [REQ_READ_OPERATION] idle_driver_disabled
    reset_dut();
    #1;
    if (mdio !== 1'bz)
        $fatal(1, "[REQ_READ_OPERATION] idle_driver_disabled: MDIO not high-Z");
    
    // [REQ_WRITE_OPERATION] write_opcode_detected
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01011);
    send_data(16'h0000);
    wait_settle();
    if (reg_write !== 1)
        $fatal(1, "[REQ_WRITE_OPERATION] write_opcode_detected: Write not asserted");
    
    // [REQ_WRITE_OPERATION] write_data_shift
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01100);
    send_data(16'h1234);
    wait_settle();
    if (reg_dout !== 16'h1234)
        $fatal(1, "[REQ_WRITE_OPERATION] write_data_shift: Data mismatch");
    
    // [REQ_WRITE_OPERATION] write_data_shift_zero
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01101);
    send_data(16'h0000);
    wait_settle();
    if (reg_dout !== 16'h0000)
        $fatal(1, "[REQ_WRITE_OPERATION] write_data_shift_zero: Data mismatch");
    
    // [REQ_WRITE_OPERATION] write_complete
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01110);
    send_data(16'hABCD);
    wait_settle();
    if (reg_write !== 1 || reg_dout !== 16'hABCD)
        $fatal(1, "[REQ_WRITE_OPERATION] write_complete: Write not completed");
    
    // [REQ_WRITE_OPERATION] write_signal_asserted
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01111);
    send_data(16'h0001);
    wait_settle();
    if (reg_write !== 1)
        $fatal(1, "[REQ_WRITE_OPERATION] write_signal_asserted: Write not asserted");
    
    // [REQ_WRITE_OPERATION] write_turnaround_first_bit
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b10000);
    send_bit(1'b1);
    send_bit(1'b1);
    send_data(16'h0000);
    wait_settle();
    if (reg_write !== 1)
        $fatal(1, "[REQ_WRITE_OPERATION] write_turnaround_first_bit: Write not asserted");
    
    // [REQ_WRITE_OPERATION] write_turnaround_second_bit
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b10001);
    send_bit(1'b1);
    send_bit(1'b1);
    send_data(16'h0000);
    wait_settle();
    if (reg_write !== 1)
        $fatal(1, "[REQ_WRITE_OPERATION] write_turnaround_second_bit: Write not asserted");
    
    // [REQ_WRITE_OPERATION] invalid_first_turnaround_bit
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b10010);
    send_bit(1'b0);
    send_bit(1'b1);
    send_data(16'h0000);
    wait_settle();
    if (reg_write !== 0)
        $fatal(1, "[REQ_WRITE_OPERATION] invalid_first_turnaround_bit: Write asserted");
    
    // [REQ_WRITE_OPERATION] invalid_second_turnaround_bit
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b10011);
    send_bit(1'b1);
    send_bit(1'b0);
    send_data(16'h0000);
    wait_settle();
    if (reg_write !== 0)
        $fatal(1, "[REQ_WRITE_OPERATION] invalid_second_turnaround_bit: Write asserted");
    
    // [REQ_WRITE_OPERATION] write_complete_zero
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b10100);
    send_data(16'h0000);
    wait_settle();
    if (reg_dout !== 16'h0000)
        $fatal(1, "[REQ_WRITE_OPERATION] write_complete_zero: Data mismatch");
    
    // [REQ_WRITE_OPERATION] write_complete_ones
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b10101);
    send_data(16'hFFFF);
    wait_settle();
    if (reg_dout !== 16'hFFFF)
        $fatal(1, "[REQ_WRITE_OPERATION] write_complete_ones: Data mismatch");
    
    // [REQ_WRITE_OPERATION] write_complete_mixed
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b10110);
    send_data(16'h5A5A);
    wait_settle();
    if (reg_dout !== 16'h5A5A)
        $fatal(1, "[REQ_WRITE_OPERATION] write_complete_mixed: Data mismatch");
    
    // [REQ_WRITE_OPERATION] write_driver_disabled
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b10111);
    send_data(16'h0000);
    wait_settle();
    if (mdio !== 1'bz)
        $fatal(1, "[REQ_WRITE_OPERATION] write_driver_disabled: MDIO not high-Z");
    
    // [REQ_ADDRESS_MISMATCH_IGNORE] phy_addr_mismatch_during_read
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(5'b11111);
    send_reg_addr(5'b11000);
    wait_settle();
    if (reg_read !== 0 || reg_addr !== 5'b0)
        $fatal(1, "[REQ_ADDRESS_MISMATCH_IGNORE] phy_addr_mismatch_during_read: Not ignored");
    
    // [REQ_ADDRESS_MISMATCH_IGNORE] phy_addr_mismatch_during_write
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(5'b11111);
    send_reg_addr(5'b11001);
    send_data(16'h1234);
    wait_settle();
    if (reg_write !== 0 || reg_dout !== 16'h0)
        $fatal(1, "[REQ_ADDRESS_MISMATCH_IGNORE] phy_addr_mismatch_during_write: Not ignored");
    
    // [REQ_FRAME_COUNTER] counter_enabled
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b11010);
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_FRAME_COUNTER] counter_enabled: Read not asserted");
    
    // [REQ_FRAME_COUNTER] counter_disabled
    reset_dut();
    #1;
    if (reg_read !== 0 || reg_write !== 0)
        $fatal(1, "[REQ_FRAME_COUNTER] counter_disabled: Control signals asserted");
    
    // [REQ_FRAME_COUNTER] preamble_terminal_count
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b11011);
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_FRAME_COUNTER] preamble_terminal_count: Read not asserted");
    
    // [REQ_FRAME_COUNTER] read_phy_terminal_count
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b11100);
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_FRAME_COUNTER] read_phy_terminal_count: Read not asserted");
    
    // [REQ_FRAME_COUNTER] write_phy_terminal_count
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b11101);
    send_data(16'h0000);
    wait_settle();
    if (reg_write !== 1)
        $fatal(1, "[REQ_FRAME_COUNTER] write_phy_terminal_count: Write not asserted");
    
    // [REQ_FRAME_COUNTER] read_register_terminal_count
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b11110);
    wait_settle();
    if (reg_read !== 1)
        $fatal(1, "[REQ_FRAME_COUNTER] read_register_terminal_count: Read not asserted");
    
    // [REQ_FRAME_COUNTER] write_register_terminal_count
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b11111);
    send_data(16'h0000);
    wait_settle();
    if (reg_write !== 1)
        $fatal(1, "[REQ_FRAME_COUNTER] write_register_terminal_count: Write not asserted");
    
    // [REQ_FRAME_COUNTER] read_data_terminal_count
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00000);
    send_bit(1'b1);
    send_bit(1'b1);
    reg_din = 16'h0000;
    read_data();
    wait_settle();
    if (reg_read !== 0)
        $fatal(1, "[REQ_FRAME_COUNTER] read_data_terminal_count: Read still asserted");
    
    // [REQ_FRAME_COUNTER] write_data_terminal_count
    reset_dut();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00001);
    send_data(16'h0000);
    wait_settle();
    if (reg_write !== 0)
        $fatal(1, "[REQ_FRAME_COUNTER] write_data_terminal_count: Write still asserted");
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
