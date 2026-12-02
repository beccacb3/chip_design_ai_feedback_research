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
logic mdio_drive_val;

// Drive mdio: when mdio_drive=1, drive value; else high-Z
assign mdio = mdio_drive ? mdio_drive_val : 1'bz;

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

// Task: reset DUT with proper synchronization
task do_reset();
begin
    reset = 1;
    mdio_drive = 0;
    @(negedge mdc);
    @(posedge mdc);  // Let DUT sample reset
    #1;              // Settle time
    reset = 0;
    @(negedge mdc);
end
endtask

// Task: send one MDIO bit (master drives)
task send_bit(input bit val);
begin
    @(negedge mdc);
    mdio_drive = 1;
    mdio_drive_val = val;
    @(posedge mdc);
    #1;
end
endtask

// Task: send one MDIO bit (slave drives, master samples)
task sample_bit(output bit val);
begin
    mdio_drive = 0;
    @(negedge mdc);
    @(posedge mdc);
    #1;
    val = mdio;
end
endtask

// Task: send preamble (32 ones + start 01)
task send_preamble();
begin
    repeat(32) send_bit(1);
    send_bit(0);
    send_bit(1);
end
endtask

// Task: send PHY address
task send_phy_addr(input [4:0] addr);
begin
    for (int i = 4; i >= 0; i--) send_bit(addr[i]);
end
endtask

// Task: send register address
task send_reg_addr(input [4:0] addr);
begin
    for (int i = 4; i >= 0; i--) send_bit(addr[i]);
end
endtask

// Task: send opcode
task send_opcode(input [1:0] op);
begin
    send_bit(op[1]);
    send_bit(op[0]);
end
endtask

// Task: send turnaround (2 bits)
task send_turnaround(input bit first, second);
begin
    send_bit(first);
    send_bit(second);
end
endtask

// Task: send write data
task send_write_data(input [15:0] data);
begin
    for (int i = 15; i >= 0; i--) send_bit(data[i]);
end
endtask

// Task: read data from slave
task read_data(output [15:0] data);
begin
    data = 16'h0000;
    for (int i = 15; i >= 0; i--) begin
        bit b;
        sample_bit(b);
        data[i] = b;
    end
end
endtask

// Task: check reg_addr output
task check_reg_addr(input [4:0] expected, input string msg);
begin
    @(negedge mdc);
    #1;
    if (reg_addr !== expected) begin
        $fatal(1, "FAIL [REQ_REG_ADDRESS_CAPTURE]: %s - expected %0d, got %0d", msg, expected, reg_addr);
    end
end
endtask

// Task: check reg_read output
task check_reg_read(input bit expected, input string msg);
begin
    @(negedge mdc);
    #1;
    if (reg_read !== expected) begin
        $fatal(1, "FAIL [REQ_READ_OPERATION]: %s - expected %0b, got %0b", msg, expected, reg_read);
    end
end
endtask

// Task: check reg_write output
task check_reg_write(input bit expected, input string msg);
begin
    @(negedge mdc);
    #1;
    if (reg_write !== expected) begin
        $fatal(1, "FAIL [REQ_WRITE_OPERATION]: %s - expected %0b, got %0b", msg, expected, reg_write);
    end
end
endtask

// Task: check reg_dout output
task check_reg_dout(input [15:0] expected, input string msg);
begin
    @(negedge mdc);
    #1;
    if (reg_dout !== expected) begin
        $fatal(1, "FAIL [REQ_WRITE_OPERATION]: %s - expected %0h, got %0h", msg, expected, reg_dout);
    end
end
endtask

// Task: check mdio high-Z
task check_mdio_highz(input string msg);
begin
    @(negedge mdc);
    #1;
    if (mdio !== 1'bz) begin
        $fatal(1, "FAIL [REQ_RESET]: %s - expected high-Z, got %0b", msg, mdio);
    end
end
endtask

// Test: reset behavior
initial begin
    // [REQ_RESET] reset_active
    do_reset();
    check_mdio_highz("reset_active");
    check_reg_read(0, "reset_active");
    check_reg_write(0, "reset_active");
    check_reg_addr(5'b00000, "reset_active");
    check_reg_dout(16'h0000, "reset_active");
    
    // [REQ_RESET] reset_active_mdio_high
    mdio_drive = 1;
    mdio_drive_val = 1;
    do_reset();
    check_mdio_highz("reset_active_mdio_high");
    
    // [REQ_RESET] reset_active_mdio_low
    mdio_drive = 1;
    mdio_drive_val = 0;
    do_reset();
    check_mdio_highz("reset_active_mdio_low");
    
    $display("RESET TESTS PASSED");
end

// Test: preamble detection and address capture
initial begin
    // Wait for reset test to complete
    #50;
    
    // [REQ_PREAMBLE_DETECTION] preamble_start, preamble_ones, start_bit_zero, start_bit_one
    do_reset();
    dev_addr = 5'b00001;
    reg_din = 16'hA5A5;
    
    // Send preamble and start
    send_preamble();
    
    // [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift, phy_addr_capture_start
    send_phy_addr(5'b00001);
    
    // [REQ_REG_ADDRESS_CAPTURE] reg_addr_shift, reg_addr_capture_start
    send_reg_addr(5'b00010);
    
    // [REQ_READ_OPERATION] read_opcode_second_bit
    send_opcode(2'b10);
    
    // [REQ_READ_OPERATION] read_turnaround_high, read_turnaround_drive_zero
    send_turnaround(1'b1, 1'b0);
    
    // [REQ_READ_OPERATION] read_load_zero, read_data_bit_zero
    // Read data
    reg_din = 16'h0000;
    #1;
    for (int i = 15; i >= 0; i--) begin
        bit b;
        sample_bit(b);
        if (b !== 0) $fatal(1, "FAIL [REQ_READ_OPERATION]: read_data_bit_zero - expected 0, got %0b", b);
    end
    
    // [REQ_READ_OPERATION] read_signal_asserted
    check_reg_read(1, "read_signal_asserted");
    
    // [REQ_READ_OPERATION] read_completion
    #20;
    check_reg_read(0, "read_completion");
    
    // [REQ_READ_OPERATION] idle_driver_disabled
    check_mdio_highz("idle_driver_disabled");
    
    $display("PREAMBLE AND READ TESTS PASSED");
end

// Test: read with ones and mixed data
initial begin
    #200;
    
    do_reset();
    dev_addr = 5'b00010;
    
    // [REQ_READ_OPERATION] read_load_ones
    reg_din = 16'hFFFF;
    send_preamble();
    send_phy_addr(5'b00010);
    send_reg_addr(5'b00000);
    send_opcode(2'b10);
    send_turnaround(1'b1, 1'b0);
    
    for (int i = 15; i >= 0; i--) begin
        bit b;
        sample_bit(b);
        if (b !== 1) $fatal(1, "FAIL [REQ_READ_OPERATION]: read_load_ones - expected 1, got %0b", b);
    end
    
    // [REQ_READ_OPERATION] read_load_mixed
    reg_din = 16'hA55A;
    send_preamble();
    send_phy_addr(5'b00010);
    send_reg_addr(5'b00001);
    send_opcode(2'b10);
    send_turnaround(1'b1, 1'b0);
    
    for (int i = 15; i >= 0; i--) begin
        bit b;
        sample_bit(b);
        if (b !== reg_din[i]) $fatal(1, "FAIL [REQ_READ_OPERATION]: read_load_mixed - bit %0d expected %0b, got %0b", i, reg_din[i], b);
    end
    
    $display("READ DATA TESTS PASSED");
end

// Test: write operation
initial begin
    #350;
    
    do_reset();
    dev_addr = 5'b00011;
    
    // [REQ_WRITE_OPERATION] write_opcode_detected, write_turnaround_first_bit, write_turnaround_second_bit
    send_preamble();
    send_phy_addr(5'b00011);
    send_reg_addr(5'b00100);
    send_opcode(2'b01);
    send_turnaround(1'b1, 1'b1);
    
    // [REQ_WRITE_OPERATION] write_data_shift, write_data_shift_zero
    send_write_data(16'h0000);
    
    // [REQ_WRITE_OPERATION] write_complete_zero, write_signal_asserted
    check_reg_write(1, "write_complete_zero");
    check_reg_dout(16'h0000, "write_complete_zero");
    
    // [REQ_WRITE_OPERATION] write_complete_ones
    send_preamble();
    send_phy_addr(5'b00011);
    send_reg_addr(5'b00101);
    send_opcode(2'b01);
    send_turnaround(1'b1, 1'b1);
    send_write_data(16'hFFFF);
    check_reg_write(1, "write_complete_ones");
    check_reg_dout(16'hFFFF, "write_complete_ones");
    
    // [REQ_WRITE_OPERATION] write_complete_mixed
    send_preamble();
    send_phy_addr(5'b00011);
    send_reg_addr(5'b00110);
    send_opcode(2'b01);
    send_turnaround(1'b1, 1'b1);
    send_write_data(16'hA55A);
    check_reg_write(1, "write_complete_mixed");
    check_reg_dout(16'hA55A, "write_complete_mixed");
    
    // [REQ_WRITE_OPERATION] write_driver_disabled
    check_mdio_highz("write_driver_disabled");
    
    $display("WRITE TESTS PASSED");
end

// Test: address mismatch
initial begin
    #500;
    
    do_reset();
    dev_addr = 5'b00100;
    
    // [REQ_ADDRESS_MISMATCH_IGNORE] phy_addr_mismatch_during_read
    send_preamble();
    send_phy_addr(5'b00101); // mismatch
    send_reg_addr(5'b00000);
    send_opcode(2'b10);
    send_turnaround(1'b1, 1'b0);
    // Should not drive data
    check_mdio_highz("phy_addr_mismatch_during_read");
    check_reg_read(0, "phy_addr_mismatch_during_read");
    
    // [REQ_ADDRESS_MISMATCH_IGNORE] phy_addr_mismatch_during_write
    send_preamble();
    send_phy_addr(5'b00110); // mismatch
    send_reg_addr(5'b00000);
    send_opcode(2'b01);
    send_turnaround(1'b1, 1'b1);
    send_write_data(16'h1234);
    check_reg_write(0, "phy_addr_mismatch_during_write");
    check_reg_dout(16'h0000, "phy_addr_mismatch_during_write");
    
    $display("ADDRESS MISMATCH TESTS PASSED");
end

// Test: frame counter and edge cases
initial begin
    #650;
    
    do_reset();
    dev_addr = 5'b00111;
    
    // [REQ_PREAMBLE_DETECTION] interrupted_preamble
    send_bit(1);
    send_bit(1);
    send_bit(0); // interrupt preamble
    send_bit(1);
    send_bit(1);
    // Should not proceed
    check_reg_read(0, "interrupted_preamble");
    
    // [REQ_PREAMBLE_DETECTION] invalid_second_start_bit
    send_preamble();
    send_bit(0);
    send_bit(0); // invalid second start bit
    // Should not proceed
    check_reg_read(0, "invalid_second_start_bit");
    
    // [REQ_PREAMBLE_DETECTION] invalid_read_opcode
    send_preamble();
    send_phy_addr(5'b00111);
    send_reg_addr(5'b00000);
    send_opcode(2'b11); // invalid
    // Should not proceed
    check_reg_read(0, "invalid_read_opcode");
    
    // [REQ_PREAMBLE_DETECTION] invalid_write_opcode
    send_preamble();
    send_phy_addr(5'b00111);
    send_reg_addr(5'b00000);
    send_opcode(2'b00); // invalid
    // Should not proceed
    check_reg_write(0, "invalid_write_opcode");
    
    // [REQ_READ_OPERATION] read_turnaround_invalid
    send_preamble();
    send_phy_addr(5'b00111);
    send_reg_addr(5'b00000);
    send_opcode(2'b10);
    send_turnaround(1'b0, 1'b0); // invalid turnaround
    // Should not drive data
    check_mdio_highz("read_turnaround_invalid");
    
    // [REQ_WRITE_OPERATION] invalid_first_turnaround_bit
    send_preamble();
    send_phy_addr(5'b00111);
    send_reg_addr(5'b00000);
    send_opcode(2'b01);
    send_turnaround(1'b0, 1'b1); // invalid first turnaround
    // Should not capture data
    check_reg_write(0, "invalid_first_turnaround_bit");
    
    // [REQ_WRITE_OPERATION] invalid_second_turnaround_bit
    send_preamble();
    send_phy_addr(5'b00111);
    send_reg_addr(5'b00000);
    send_opcode(2'b01);
    send_turnaround(1'b1, 1'b0); // invalid second turnaround
    // Should not capture data
    check_reg_write(0, "invalid_second_turnaround_bit");
    
    $display("EDGE CASE TESTS PASSED");
end

// Test: register address extremes
initial begin
    #800;
    
    do_reset();
    dev_addr = 5'b01000;
    
    // [REQ_REG_ADDRESS_CAPTURE] read_register_minimum
    send_preamble();
    send_phy_addr(5'b01000);
    send_reg_addr(5'b00000);
    send_opcode(2'b10);
    send_turnaround(1'b1, 1'b0);
    check_reg_addr(5'b00000, "read_register_minimum");
    
    // [REQ_REG_ADDRESS_CAPTURE] read_register_maximum
    send_preamble();
    send_phy_addr(5'b01000);
    send_reg_addr(5'b11111);
    send_opcode(2'b10);
    send_turnaround(1'b1, 1'b0);
    check_reg_addr(5'b11111, "read_register_maximum");
    
    // [REQ_REG_ADDRESS_CAPTURE] write_register_minimum
    send_preamble();
    send_phy_addr(5'b01000);
    send_reg_addr(5'b00000);
    send_opcode(2'b01);
    send_turnaround(1'b1, 1'b1);
    send_write_data(16'h0000);
    check_reg_addr(5'b00000, "write_register_minimum");
    
    // [REQ_REG_ADDRESS_CAPTURE] write_register_maximum
    send_preamble();
    send_phy_addr(5'b01000);
    send_reg_addr(5'b11111);
    send_opcode(2'b01);
    send_turnaround(1'b1, 1'b1);
    send_write_data(16'h0000);
    check_reg_addr(5'b11111, "write_register_maximum");
    
    $display("REGISTER ADDRESS EXTREME TESTS PASSED");
end

// Test: PHY address extremes
initial begin
    #950;
    
    do_reset();
    dev_addr = 5'b01001;
    
    // [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift_zero
    send_preamble();
    send_phy_addr(5'b00000);
    send_reg_addr(5'b00000);
    send_opcode(2'b10);
    send_turnaround(1'b1, 1'b0);
    // Should not match
    check_reg_read(0, "phy_addr_shift_zero");
    
    // [REQ_PHY_ADDRESS_CAPTURE] read_address_match
    send_preamble();
    send_phy_addr(5'b01001);
    send_reg_addr(5'b00000);
    send_opcode(2'b10);
    send_turnaround(1'b1, 1'b0);
    check_reg_read(1, "read_address_match");
    
    // [REQ_PHY_ADDRESS_CAPTURE] write_address_match
    send_preamble();
    send_phy_addr(5'b01001);
    send_reg_addr(5'b00000);
    send_opcode(2'b01);
    send_turnaround(1'b1, 1'b1);
    send_write_data(16'h0000);
    check_reg_write(1, "write_address_match");
    
    $display("PHY ADDRESS EXTREME TESTS PASSED");
end

// Final test completion
initial begin
    #1200;
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
