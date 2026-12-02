`timescale 1ns/1ps

module tb_mdio_slave;

// DUT signals
logic reset;
logic mdc;
wire mdio;
logic [4:0] dev_addr;
logic [4:0] reg_addr;
logic reg_read;
logic reg_write;
logic [15:0] reg_dout;
logic [15:0] reg_din;

// Testbench signals
logic mdio_drive;
logic mdio_out;
logic mdio_oe;

// MDIO frame fields
logic [4:0] phy_addr;
logic [4:0] reg_addr_field;
logic [1:0] op_code;
logic [15:0] write_data;
logic [15:0] read_data;

// Expected outputs
logic [4:0] exp_reg_addr;
logic exp_reg_read;
logic exp_reg_write;
logic [15:0] exp_reg_dout;

// Test control
int test_count;

// MDIO bidirectional control
assign mdio = mdio_oe ? mdio_out : 1'bz;
assign mdio_drive = mdio;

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
    forever #50 mdc = ~mdc; // 10MHz clock
end

// Task to initialize
task automatic init();
    reset = 1;
    dev_addr = 5'b00000;
    reg_din = 16'h0000;
    mdio_oe = 0;
    mdio_out = 0;
    exp_reg_addr = 5'b00000;
    exp_reg_read = 0;
    exp_reg_write = 0;
    exp_reg_dout = 16'h0000;
    test_count = 0;
    @(posedge mdc);
    reset = 0;
    @(posedge mdc);
endtask

// Task to send MDIO frame
task automatic send_mdio_frame(
    input logic [4:0] phy_addr_in,
    input logic [4:0] reg_addr_in,
    input logic [1:0] op_in,
    input logic [15:0] data_in,
    input logic drive_data
);
    int i;
    
    // Send preamble (32 ones)
    for (i = 0; i < 32; i++) begin
        mdio_oe = 1;
        mdio_out = 1;
        @(negedge mdc);
    end
    
    // Send ST (2 bits: 01)
    mdio_oe = 1;
    mdio_out = 0;
    @(negedge mdc);
    mdio_out = 1;
    @(negedge mdc);
    
    // Send OP (2 bits)
    mdio_oe = 1;
    mdio_out = op_in[1];
    @(negedge mdc);
    mdio_out = op_in[0];
    @(negedge mdc);
    
    // Send PHY address (5 bits)
    for (i = 4; i >= 0; i--) begin
        mdio_oe = 1;
        mdio_out = phy_addr_in[i];
        @(negedge mdc);
    end
    
    // Send REG address (5 bits)
    for (i = 4; i >= 0; i--) begin
        mdio_oe = 1;
        mdio_out = reg_addr_in[i];
        @(negedge mdc);
    end
    
    // TA (2 bits)
    if (op_in == 2'b10) begin // Read operation
        mdio_oe = 0; // High-Z for first TA bit
        @(negedge mdc);
        mdio_oe = 0; // Slave drives second TA bit
        @(negedge mdc);
    end else begin // Write operation
        mdio_oe = 1;
        mdio_out = 1;
        @(negedge mdc);
        mdio_out = 0;
        @(negedge mdc);
    end
    
    // Data phase
    if (op_in == 2'b10) begin // Read - slave drives
        mdio_oe = 0;
        for (i = 0; i < 16; i++) begin
            @(negedge mdc);
        end
    end else begin // Write - master drives
        mdio_oe = 1;
        for (i = 15; i >= 0; i--) begin
            mdio_out = data_in[i];
            @(negedge mdc);
        end
    end
    
    mdio_oe = 0;
endtask

// Task to check outputs during data phase
task automatic check_data_phase(
    input string test_name,
    input logic [4:0] exp_addr,
    input logic exp_read,
    input logic exp_write,
    input logic [15:0] exp_dout
);
    @(posedge mdc);
    #1;
    if (reg_addr !== exp_addr) begin
        $fatal(1, "FAIL: %s - reg_addr mismatch. Expected %05b, got %05b", test_name, exp_addr, reg_addr);
    end
    if (reg_read !== exp_read) begin
        $fatal(1, "FAIL: %s - reg_read mismatch. Expected %b, got %b", test_name, exp_read, reg_read);
    end
    if (reg_write !== exp_write) begin
        $fatal(1, "FAIL: %s - reg_write mismatch. Expected %b, got %b", test_name, exp_write, reg_write);
    end
    if (reg_dout !== exp_dout) begin
        $fatal(1, "FAIL: %s - reg_dout mismatch. Expected %04h, got %04h", test_name, exp_dout, reg_dout);
    end
endtask

// Task to check outputs after frame completion
task automatic check_frame_complete(
    input string test_name,
    input logic [4:0] exp_addr,
    input logic exp_read,
    input logic exp_write,
    input logic [15:0] exp_dout
);
    @(posedge mdc);
    #1;
    if (reg_addr !== exp_addr) begin
        $fatal(1, "FAIL: %s - reg_addr mismatch. Expected %05b, got %05b", test_name, exp_addr, reg_addr);
    end
    if (reg_read !== exp_read) begin
        $fatal(1, "FAIL: %s - reg_read mismatch. Expected %b, got %b", test_name, exp_read, reg_read);
    end
    if (reg_write !== exp_write) begin
        $fatal(1, "FAIL: %s - reg_write mismatch. Expected %b, got %b", test_name, exp_write, reg_write);
    end
    if (reg_dout !== exp_dout) begin
        $fatal(1, "FAIL: %s - reg_dout mismatch. Expected %04h, got %04h", test_name, exp_dout, reg_dout);
    end
    test_count++;
endtask

// Test 1: Reset behavior
task automatic test_reset();
    init();
    @(posedge mdc);
    #1;
    if (reg_addr !== 5'b00000) $fatal(1, "FAIL: Reset - reg_addr not zero");
    if (reg_read !== 0) $fatal(1, "FAIL: Reset - reg_read not zero");
    if (reg_write !== 0) $fatal(1, "FAIL: Reset - reg_write not zero");
    if (reg_dout !== 16'h0000) $fatal(1, "FAIL: Reset - reg_dout not zero");
    test_count++;
    $display("PASS: Reset behavior");
endtask

// Test 2: Write operation with matching address
task automatic test_write_match();
    init();
    dev_addr = 5'b00101;
    reg_din = 16'hA5A5;
    
    send_mdio_frame(5'b00101, 5'b01010, 2'b01, 16'h1234, 1);
    
    // Check during data phase
    check_data_phase("Write match", 5'b01010, 0, 1, 16'h0000);
    
    // Check after frame completion
    check_frame_complete("Write match", 5'b01010, 0, 0, 16'h0000);
    
    // Check that reg_din was captured
    @(posedge mdc);
    #1;
    if (reg_din !== 16'h1234) begin
        $fatal(1, "FAIL: Write match - reg_din not updated. Expected %04h, got %04h", 16'h1234, reg_din);
    end
    $display("PASS: Write operation with matching address");
endtask

// Test 3: Read operation with matching address
task automatic test_read_match();
    init();
    dev_addr = 5'b00101;
    reg_din = 16'hDEAD;
    
    send_mdio_frame(5'b00101, 5'b01010, 2'b10, 16'h0000, 0);
    
    // Check during data phase
    check_data_phase("Read match", 5'b01010, 1, 0, 16'hDEAD);
    
    // Check after frame completion
    check_frame_complete("Read match", 5'b01010, 0, 0, 16'hDEAD);
    
    // Check MDIO data output
    @(negedge mdc);
    #1;
    if (mdio !== 1'b1) $fatal(1, "FAIL: Read match - MDIO should be high during TA");
    
    $display("PASS: Read operation with matching address");
endtask

// Test 4: Write operation with non-matching address
task automatic test_write_no_match();
    init();
    dev_addr = 5'b00101;
    reg_din = 16'h0000;
    
    send_mdio_frame(5'b01010, 5'b01010, 2'b01, 16'h5678, 1);
    
    // Check during data phase - should be inactive
    check_data_phase("Write no match", 5'b00000, 0, 0, 16'h0000);
    
    // Check after frame completion
    check_frame_complete("Write no match", 5'b00000, 0, 0, 16'h0000);
    if (reg_din !== 16'h0000) $fatal(1, "FAIL: Write no match - reg_din should not change");
    $display("PASS: Write operation with non-matching address");
endtask

// Test 5: Read operation with non-matching address
task automatic test_read_no_match();
    init();
    dev_addr = 5'b00101;
    reg_din = 16'hCAFE;
    
    send_mdio_frame(5'b01010, 5'b01010, 2'b10, 16'h0000, 0);
    
    // Check during data phase - should be inactive
    check_data_phase("Read no match", 5'b00000, 0, 0, 16'h0000);
    
    // Check after frame completion
    check_frame_complete("Read no match", 5'b00000, 0, 0, 16'h0000);
    $display("PASS: Read operation with non-matching address");
endtask

// Test 6: Multiple operations - write then read
task automatic test_write_then_read();
    init();
    dev_addr = 5'b00011;
    reg_din = 16'h0000;
    
    // Write operation
    send_mdio_frame(5'b00011, 5'b00100, 2'b01, 16'hABCD, 1);
    check_data_phase("Write then read - write", 5'b00100, 0, 1, 16'h0000);
    check_frame_complete("Write then read - write", 5'b00100, 0, 0, 16'h0000);
    
    // Update expected data
    reg_din = 16'hABCD;
    
    // Read operation
    send_mdio_frame(5'b00011, 5'b00100, 2'b10, 16'h0000, 0);
    check_data_phase("Write then read - read", 5'b00100, 1, 0, 16'hABCD);
    check_frame_complete("Write then read - read", 5'b00100, 0, 0, 16'hABCD);
    
    $display("PASS: Write then read operations");
endtask

// Test 7: Boundary addresses
task automatic test_boundary_addresses();
    init();
    dev_addr = 5'b11111;
    reg_din = 16'h0000;
    
    // Write to max address
    send_mdio_frame(5'b11111, 5'b11111, 2'b01, 16'hFFFF, 1);
    check_data_phase("Boundary write", 5'b11111, 0, 1, 16'h0000);
    check_frame_complete("Boundary write", 5'b11111, 0, 0, 16'h0000);
    
    // Read from max address
    reg_din = 16'hFFFF;
    send_mdio_frame(5'b11111, 5'b11111, 2'b10, 16'h0000, 0);
    check_data_phase("Boundary read", 5'b11111, 1, 0, 16'hFFFF);
    check_frame_complete("Boundary read", 5'b11111, 0, 0, 16'hFFFF);
    
    $display("PASS: Boundary address tests");
endtask

// Test 8: Invalid operation codes
task automatic test_invalid_op();
    init();
    dev_addr = 5'b00001;
    reg_din = 16'h0000;
    
    // Test op code 00
    send_mdio_frame(5'b00001, 5'b00001, 2'b00, 16'h1234, 1);
    check_data_phase("Invalid op 00", 5'b00000, 0, 0, 16'h0000);
    check_frame_complete("Invalid op 00", 5'b00000, 0, 0, 16'h0000);
    
    // Test op code 11
    send_mdio_frame(5'b00001, 5'b00001, 2'b11, 16'h1234, 1);
    check_data_phase("Invalid op 11", 5'b00000, 0, 0, 16'h0000);
    check_frame_complete("Invalid op 11", 5'b00000, 0, 0, 16'h0000);
    
    $display("PASS: Invalid operation codes");
endtask

// Test 9: Consecutive operations
task automatic test_consecutive_ops();
    init();
    dev_addr = 5'b01010;
    reg_din = 16'h0000;
    
    // Multiple writes
    for (int i = 0; i < 5; i++) begin
        logic [4:0] reg_addr_i;
        logic [15:0] data_i;
        reg_addr_i = i[4:0];
        data_i = 16'h1000 + i;
        send_mdio_frame(5'b01010, reg_addr_i, 2'b01, data_i, 1);
        check_data_phase($sformatf("Consecutive write %0d", i), reg_addr_i, 0, 1, 16'h0000);
        check_frame_complete($sformatf("Consecutive write %0d", i), reg_addr_i, 0, 0, 16'h0000);
        reg_din = data_i;
    end
    
    // Multiple reads
    for (int i = 0; i < 5; i++) begin
        logic [4:0] reg_addr_i;
        logic [15:0] data_i;
        reg_addr_i = i[4:0];
        data_i = 16'h2000 + i;
        reg_din = data_i;
        send_mdio_frame(5'b01010, reg_addr_i, 2'b10, 16'h0000, 0);
        check_data_phase($sformatf("Consecutive read %0d", i), reg_addr_i, 1, 0, data_i);
        check_frame_complete($sformatf("Consecutive read %0d", i), reg_addr_i, 0, 0, data_i);
    end
    
    $display("PASS: Consecutive operations");
endtask

// Test 10: Reset during operation
task automatic test_reset_during_op();
    init();
    dev_addr = 5'b00101;
    reg_din = 16'h0000;
    
    // Start a write operation
    send_mdio_frame(5'b00101, 5'b01010, 2'b01, 16'h1234, 1);
    
    // Assert reset mid-operation
    @(negedge mdc);
    reset = 1;
    @(posedge mdc);
    #1;
    if (reg_addr !== 5'b00000) $fatal(1, "FAIL: Reset during op - reg_addr not cleared");
    if (reg_read !== 0) $fatal(1, "FAIL: Reset during op - reg_read not cleared");
    if (reg_write !== 0) $fatal(1, "FAIL: Reset during op - reg_write not cleared");
    if (reg_dout !== 16'h0000) $fatal(1, "FAIL: Reset during op - reg_dout not cleared");
    
    reset = 0;
    test_count++;
    $display("PASS: Reset during operation");
endtask

// Main test sequence
initial begin
    $display("Starting MDIO Slave Testbench");
    
    test_reset();
    test_write_match();
    test_read_match();
    test_write_no_match();
    test_read_no_match();
    test_write_then_read();
    test_boundary_addresses();
    test_invalid_op();
    test_consecutive_ops();
    test_reset_during_op();
    
    $display("ALL TESTS PASSED");
    $display("Total tests executed: %0d", test_count);
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
