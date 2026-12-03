`timescale 1ns/1ps

module tb_mdio_slave;

// DUT interface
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
logic mdio_oe;

// Drive mdio: when mdio_oe=1, drive value; else high-Z
assign mdio = mdio_oe ? mdio_value : 1'bz;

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

// Testbench variables
logic [4:0] expected_reg_addr;
logic expected_reg_read;
logic expected_reg_write;
logic [15:0] expected_reg_dout;
logic [15:0] expected_reg_din;

// MDIO frame generation
task send_mdio_frame;
    input [4:0] phy_addr;
    input [4:0] reg_addr_val;
    input op_read; // 1=read, 0=write
    input [15:0] write_data;
    input match_addr; // 1=phy_addr matches dev_addr
    input [15:0] read_data; // data to return for read
    begin
        // Preamble: 32 ones
        mdio_oe = 1;
        mdio_value = 1;
        repeat (32) @(negedge mdc);
        
        // Start of frame: 01
        mdio_value = 0;
        @(negedge mdc);
        mdio_value = 1;
        @(negedge mdc);
        
        // Operation code: 10=read, 01=write
        if (op_read) begin
            mdio_value = 1;
            @(negedge mdc);
            mdio_value = 0;
            @(negedge mdc);
        end else begin
            mdio_value = 0;
            @(negedge mdc);
            mdio_value = 1;
            @(negedge mdc);
        end
        
        // PHY address (5 bits)
        for (int i = 4; i >= 0; i--) begin
            mdio_value = phy_addr[i];
            @(negedge mdc);
        end
        
        // Register address (5 bits)
        for (int i = 4; i >= 0; i--) begin
            mdio_value = reg_addr_val[i];
            @(negedge mdc);
        end
        
        // Turnaround: 2 bits
        if (op_read) begin
            // Read: slave drives after 2 turnaround bits
            mdio_oe = 0; // release bus
            @(negedge mdc);
            @(negedge mdc);
            // Now slave drives data
            mdio_oe = 0; // keep high-Z, slave drives
        end else begin
            // Write: master drives 2 turnaround bits (10)
            mdio_value = 1;
            @(negedge mdc);
            mdio_value = 0;
            @(negedge mdc);
        end
        
        // Data phase
        if (op_read) begin
            // Read: slave drives data, we sample
            mdio_oe = 0;
            for (int i = 15; i >= 0; i--) begin
                @(negedge mdc);
                // Sample mdio at negedge (DUT drives on posedge)
                if (mdio !== read_data[i]) begin
                    $fatal(1, "FAIL: Read data bit %0d mismatch, expected %b, got %b", i, read_data[i], mdio);
                end
            end
            // Release bus
            @(negedge mdc);
            mdio_oe = 1;
            mdio_value = 1;
        end else begin
            // Write: master drives data
            mdio_oe = 1;
            for (int i = 15; i >= 0; i--) begin
                mdio_value = write_data[i];
                @(negedge mdc);
            end
            mdio_oe = 1;
            mdio_value = 1;
        end
        
        // Idle
        mdio_oe = 1;
        mdio_value = 1;
        repeat (2) @(negedge mdc);
    end
endtask

// Reset task
task reset_dut;
    begin
        reset = 1;
        mdio_oe = 1;
        mdio_value = 1;
        dev_addr = 5'b00000;
        reg_din = 16'h0000;
        repeat (2) @(negedge mdc);
        reset = 0;
        @(negedge mdc);
    end
endtask

// Check outputs after frame (for reg_addr and reg_dout)
task check_outputs_after;
    input [4:0] exp_addr;
    input [15:0] exp_dout;
    begin
        @(negedge mdc);
        #1;
        if (reg_addr !== exp_addr) begin
            $fatal(1, "FAIL: reg_addr mismatch, expected %h, got %h", exp_addr, reg_addr);
        end
        if (reg_dout !== exp_dout) begin
            $fatal(1, "FAIL: reg_dout mismatch, expected %h, got %h", exp_dout, reg_dout);
        end
    end
endtask

// Check outputs during data phase
task check_outputs_during;
    input [4:0] exp_addr;
    input exp_read;
    input exp_write;
    input [15:0] exp_dout;
    begin
        // Sample at posedge to avoid race with DUT updates
        @(posedge mdc);
        #1; // small delay to allow outputs to settle
        if (reg_addr !== exp_addr) begin
            $fatal(1, "FAIL: reg_addr mismatch during data phase, expected %h, got %h", exp_addr, reg_addr);
        end
        if (reg_read !== exp_read) begin
            $fatal(1, "FAIL: reg_read mismatch during data phase, expected %b, got %b", exp_read, reg_read);
        end
        if (reg_write !== exp_write) begin
            $fatal(1, "FAIL: reg_write mismatch during data phase, expected %b, got %b", exp_write, reg_write);
        end
        if (reg_dout !== exp_dout) begin
            $fatal(1, "FAIL: reg_dout mismatch during data phase, expected %h, got %h", exp_dout, reg_dout);
        end
    end
endtask

// Check outputs during write data phase
task check_write_during;
    input [4:0] exp_addr;
    input [15:0] exp_dout;
    begin
        // Sample during data phase (after first data bit)
        @(posedge mdc);
        #1;
        if (reg_addr !== exp_addr) begin
            $fatal(1, "FAIL: reg_addr mismatch during write, expected %h, got %h", exp_addr, reg_addr);
        end
        if (reg_write !== 1) begin
            $fatal(1, "FAIL: reg_write not asserted during write, expected 1, got %b", reg_write);
        end
        if (reg_read !== 0) begin
            $fatal(1, "FAIL: reg_read asserted during write, expected 0, got %b", reg_read);
        end
        if (reg_dout !== exp_dout) begin
            $fatal(1, "FAIL: reg_dout mismatch during write, expected %h, got %h", exp_dout, reg_dout);
        end
    end
endtask

// Check outputs during read data phase
task check_read_during;
    input [4:0] exp_addr;
    input [15:0] exp_dout;
    begin
        // Sample during data phase (after first data bit)
        @(posedge mdc);
        #1;
        if (reg_addr !== exp_addr) begin
            $fatal(1, "FAIL: reg_addr mismatch during read, expected %h, got %h", exp_addr, reg_addr);
        end
        if (reg_read !== 1) begin
            $fatal(1, "FAIL: reg_read not asserted during read, expected 1, got %b", reg_read);
        end
        if (reg_write !== 0) begin
            $fatal(1, "FAIL: reg_write asserted during read, expected 0, got %b", reg_write);
        end
        if (reg_dout !== exp_dout) begin
            $fatal(1, "FAIL: reg_dout mismatch during read, expected %h, got %h", exp_dout, reg_dout);
        end
    end
endtask

// Main test sequence
initial begin
    // Initialize
    reset_dut();
    
    // Test 1: Write operation with matching address
    dev_addr = 5'b10101;
    reg_din = 16'hDEAD;
    send_mdio_frame(5'b10101, 5'b01010, 0, 16'h1234, 1, 16'h0000);
    check_write_during(5'b01010, 16'h1234);
    check_outputs_after(5'b01010, 16'h1234);
    $display("Test 1 PASSED: Write with matching address");
    
    // Test 2: Read operation with matching address
    dev_addr = 5'b10101;
    reg_din = 16'hBEEF;
    send_mdio_frame(5'b10101, 5'b01010, 1, 16'h0000, 1, 16'hBEEF);
    check_read_during(5'b01010, 16'hBEEF);
    check_outputs_after(5'b01010, 16'hBEEF);
    $display("Test 2 PASSED: Read with matching address");
    
    // Test 3: Write operation with non-matching address (should be ignored)
    dev_addr = 5'b10101;
    reg_din = 16'h0000;
    send_mdio_frame(5'b01010, 5'b00100, 0, 16'hABCD, 0, 16'h0000);
    // Outputs should remain unchanged from previous
    check_outputs_after(5'b01010, 16'hBEEF);
    $display("Test 3 PASSED: Write with non-matching address ignored");
    
    // Test 4: Read operation with non-matching address (should be ignored)
    dev_addr = 5'b10101;
    reg_din = 16'h0000;
    send_mdio_frame(5'b01010, 5'b00100, 1, 16'h0000, 0, 16'h0000);
    check_outputs_after(5'b01010, 16'hBEEF);
    $display("Test 4 PASSED: Read with non-matching address ignored");
    
    // Test 5: Write to different register address
    dev_addr = 5'b10101;
    reg_din = 16'hCAFE;
    send_mdio_frame(5'b10101, 5'b11111, 0, 16'h5678, 1, 16'h0000);
    check_write_during(5'b11111, 16'h5678);
    check_outputs_after(5'b11111, 16'h5678);
    $display("Test 5 PASSED: Write to different register address");
    
    // Test 6: Read from different register address
    dev_addr = 5'b10101;
    reg_din = 16'h1234;
    send_mdio_frame(5'b10101, 5'b11111, 1, 16'h0000, 1, 16'h1234);
    check_read_during(5'b11111, 16'h1234);
    check_outputs_after(5'b11111, 16'h1234);
    $display("Test 6 PASSED: Read from different register address");
    
    // Test 7: Reset behavior
    reset = 1;
    repeat (2) @(negedge mdc);
    reset = 0;
    @(negedge mdc);
    #1;
    if (reg_addr !== 5'b00000 || reg_read !== 0 || reg_write !== 0 || reg_dout !== 16'h0000) begin
        $fatal(1, "FAIL: Reset values incorrect");
    end
    $display("Test 7 PASSED: Reset behavior");
    
    // Test 8: Write with all zeros data
    dev_addr = 5'b00000;
    reg_din = 16'h0000;
    send_mdio_frame(5'b00000, 5'b00000, 0, 16'h0000, 1, 16'h0000);
    check_write_during(5'b00000, 16'h0000);
    check_outputs_after(5'b00000, 16'h0000);
    $display("Test 8 PASSED: Write with all zeros");
    
    // Test 9: Read with all ones data
    dev_addr = 5'b11111;
    reg_din = 16'hFFFF;
    send_mdio_frame(5'b11111, 5'b11111, 1, 16'h0000, 1, 16'hFFFF);
    check_read_during(5'b11111, 16'hFFFF);
    check_outputs_after(5'b11111, 16'hFFFF);
    $display("Test 9 PASSED: Read with all ones");
    
    // Test 10: Write with all ones data
    dev_addr = 5'b11111;
    reg_din = 16'hFFFF;
    send_mdio_frame(5'b11111, 5'b11111, 0, 16'hFFFF, 1, 16'h0000);
    check_write_during(5'b11111, 16'hFFFF);
    check_outputs_after(5'b11111, 16'hFFFF);
    $display("Test 10 PASSED: Write with all ones");
    
    // Test 11: Read with all zeros data
    dev_addr = 5'b00000;
    reg_din = 16'h0000;
    send_mdio_frame(5'b00000, 5'b00000, 1, 16'h0000, 1, 16'h0000);
    check_read_during(5'b00000, 16'h0000);
    check_outputs_after(5'b00000, 16'h0000);
    $display("Test 11 PASSED: Read with all zeros");
    
    // Test 12: Multiple operations back-to-back
    dev_addr = 5'b10101;
    reg_din = 16'h1111;
    send_mdio_frame(5'b10101, 5'b00001, 0, 16'h2222, 1, 16'h0000);
    check_write_during(5'b00001, 16'h2222);
    check_outputs_after(5'b00001, 16'h2222);
    
    reg_din = 16'h3333;
    send_mdio_frame(5'b10101, 5'b00010, 1, 16'h0000, 1, 16'h3333);
    check_read_during(5'b00010, 16'h3333);
    check_outputs_after(5'b00010, 16'h3333);
    
    reg_din = 16'h4444;
    send_mdio_frame(5'b10101, 5'b00011, 0, 16'h5555, 1, 16'h0000);
    check_write_during(5'b00011, 16'h5555);
    check_outputs_after(5'b00011, 16'h5555);
    $display("Test 12 PASSED: Multiple operations back-to-back");
    
    // Test 13: Address boundary - all zeros
    dev_addr = 5'b00000;
    reg_din = 16'hAAAA;
    send_mdio_frame(5'b00000, 5'b00000, 0, 16'hBBBB, 1, 16'h0000);
    check_write_during(5'b00000, 16'hBBBB);
    check_outputs_after(5'b00000, 16'hBBBB);
    $display("Test 13 PASSED: Address boundary all zeros");
    
    // Test 14: Address boundary - all ones
    dev_addr = 5'b11111;
    reg_din = 16'hCCCC;
    send_mdio_frame(5'b11111, 5'b11111, 1, 16'h0000, 1, 16'hCCCC);
    check_read_during(5'b11111, 16'hCCCC);
    check_outputs_after(5'b11111, 16'hCCCC);
    $display("Test 14 PASSED: Address boundary all ones");
    
    // Test 15: Write then read same register
    dev_addr = 5'b01101;
    reg_din = 16'h1234;
    send_mdio_frame(5'b01101, 5'b00110, 0, 16'hABCD, 1, 16'h0000);
    check_write_during(5'b00110, 16'hABCD);
    check_outputs_after(5'b00110, 16'hABCD);
    
    reg_din = 16'hABCD;
    send_mdio_frame(5'b01101, 5'b00110, 1, 16'h0000, 1, 16'hABCD);
    check_read_during(5'b00110, 16'hABCD);
    check_outputs_after(5'b00110, 16'hABCD);
    $display("Test 15 PASSED: Write then read same register");
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Watchdog timeout
initial begin
    #100000;
    $fatal(1, "FAIL: Simulation timeout");
end

endmodule
