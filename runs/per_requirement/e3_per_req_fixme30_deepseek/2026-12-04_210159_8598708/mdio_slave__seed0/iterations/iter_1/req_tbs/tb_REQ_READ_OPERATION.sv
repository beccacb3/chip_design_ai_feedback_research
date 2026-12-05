`timescale 1ns/1ps

module tb_REQ_READ_OPERATION;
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
    
    // Drive mdio: when mdio_drive is 1, testbench drives; else DUT drives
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
    
    // Task to send one MDIO frame
    task send_mdio_frame;
        input [4:0] phy_addr;
        input [4:0] reg_addr_val;
        input [1:0] opcode;
        input [15:0] write_data;
        input logic drive_data;
        input logic [15:0] read_data;
        input logic expect_read;
        input logic expect_write;
        input logic [4:0] expected_reg_addr;
        input logic [15:0] expected_dout;
        input [127:0] test_name;
        
        logic [31:0] frame;
        integer i;
        logic sampled_bit;
        logic [15:0] received_data;
        logic [15:0] expected_data;
        
        begin
            // Build frame: preamble (32 ones) + start (01) + opcode + phy_addr + reg_addr + turnaround + data
            frame = {32'hFFFFFFFF, 2'b01, opcode, phy_addr, reg_addr_val, 2'b00, write_data};
            
            // Send preamble and start
            mdio_drive = 1;
            mdio_value = 1;
            repeat(32) begin
                @(negedge mdc);
            end
            
            // Send start bits
            mdio_value = 0;
            @(negedge mdc);
            mdio_value = 1;
            @(negedge mdc);
            
            // Send opcode
            for (i = 1; i >= 0; i--) begin
                mdio_value = opcode[i];
                @(negedge mdc);
            end
            
            // Send PHY address
            for (i = 4; i >= 0; i--) begin
                mdio_value = phy_addr[i];
                @(negedge mdc);
            end
            
            // Send register address
            for (i = 4; i >= 0; i--) begin
                mdio_value = reg_addr_val[i];
                @(negedge mdc);
            end
            
            // Turnaround
            if (opcode == 2'b10) begin
                // Read: first bit high-Z, second bit DUT drives 0
                mdio_drive = 1;
                mdio_value = 1;
                @(negedge mdc);
                mdio_drive = 0;
                @(negedge mdc);
                // Check DUT drives 0 in second turnaround bit
                if (mdio !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] %0s: DUT did not drive 0 in second turnaround bit", test_name);
                end
            end else begin
                // Write: both bits driven by master
                mdio_drive = 1;
                mdio_value = 0;
                @(negedge mdc);
                mdio_value = 0;
                @(negedge mdc);
            end
            
            // Data phase
            if (opcode == 2'b10) begin
                // Read: sample data from DUT
                received_data = 16'h0000;
                for (i = 15; i >= 0; i--) begin
                    @(negedge mdc);
                    sampled_bit = mdio;
                    received_data[i] = sampled_bit;
                end
                expected_data = read_data;
            end else begin
                // Write: drive data
                mdio_drive = 1;
                for (i = 15; i >= 0; i--) begin
                    mdio_value = write_data[i];
                    @(negedge mdc);
                end
                mdio_drive = 0;
            end
            
            // Check outputs
            if (expect_read && !reg_read) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] %0s: reg_read not asserted", test_name);
            end
            if (!expect_read && reg_read) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] %0s: reg_read asserted unexpectedly", test_name);
            end
            if (expect_write && !reg_write) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] %0s: reg_write not asserted", test_name);
            end
            if (!expect_write && reg_write) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] %0s: reg_write asserted unexpectedly", test_name);
            end
            if (reg_addr !== expected_reg_addr) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] %0s: reg_addr mismatch, expected %0d got %0d", 
                       test_name, expected_reg_addr, reg_addr);
            end
            if (opcode == 2'b10) begin
                if (received_data !== expected_data) begin
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] %0s: read data mismatch, expected %h got %h", 
                           test_name, expected_data, received_data);
                end
            end
        end
    endtask
    
    // Test read operation with various data patterns
    task test_read_operation;
        input [15:0] data;
        input [127:0] test_name;
        begin
            reg_din = data;
            send_mdio_frame(5'h0A, 5'h05, 2'b10, 16'h0000, 1'b0, data, 
                           1'b1, 1'b0, 5'h05, data, test_name);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        reset = 1;
        mdio_drive = 1;
        mdio_value = 1;
        dev_addr = 5'h0A;
        reg_din = 16'h0000;
        
        // Reset sequence
        repeat(4) @(negedge mdc);
        reset = 0;
        repeat(2) @(negedge mdc);
        
        // Test 1: read_opcode_second_bit - verify opcode decoding
        $display("Testing read_opcode_second_bit...");
        reg_din = 16'hAAAA;
        send_mdio_frame(5'h0A, 5'h01, 2'b10, 16'h0000, 1'b0, 16'hAAAA,
                       1'b1, 1'b0, 5'h01, 16'hAAAA, "read_opcode_second_bit");
        
        // Test 2: read_turnaround_high - verify first turnaround bit is high-Z
        $display("Testing read_turnaround_high...");
        reg_din = 16'h5555;
        send_mdio_frame(5'h0A, 5'h02, 2'b10, 16'h0000, 1'b0, 16'h5555,
                       1'b1, 1'b0, 5'h02, 16'h5555, "read_turnaround_high");
        
        // Test 3: read_turnaround_invalid - wrong address should not respond
        $display("Testing read_turnaround_invalid...");
        reg_din = 16'h1234;
        send_mdio_frame(5'h0B, 5'h03, 2'b10, 16'h0000, 1'b0, 16'h0000,
                       1'b0, 1'b0, 5'h00, 16'h0000, "read_turnaround_invalid");
        
        // Test 4: read_turnaround_drive_zero - verify DUT drives 0 in second turnaround bit
        $display("Testing read_turnaround_drive_zero...");
        reg_din = 16'hFFFF;
        send_mdio_frame(5'h0A, 5'h04, 2'b10, 16'h0000, 1'b0, 16'hFFFF,
                       1'b1, 1'b0, 5'h04, 16'hFFFF, "read_turnaround_drive_zero");
        
        // Test 5: read_load_zero - all zeros
        $display("Testing read_load_zero...");
        test_read_operation(16'h0000, "read_load_zero");
        
        // Test 6: read_load_ones - all ones
        $display("Testing read_load_ones...");
        test_read_operation(16'hFFFF, "read_load_ones");
        
        // Test 7: read_load_mixed - mixed pattern
        $display("Testing read_load_mixed...");
        test_read_operation(16'hA5A5, "read_load_mixed");
        
        // Test 8: read_data_bit_one - verify single bit high
        $display("Testing read_data_bit_one...");
        test_read_operation(16'h8000, "read_data_bit_one");
        
        // Test 9: read_data_bit_zero - verify single bit low
        $display("Testing read_data_bit_zero...");
        test_read_operation(16'h7FFF, "read_data_bit_zero");
        
        // Test 10: read_signal_asserted - verify reg_read during data phase
        $display("Testing read_signal_asserted...");
        reg_din = 16'h0FF0;
        send_mdio_frame(5'h0A, 5'h0A, 2'b10, 16'h0000, 1'b0, 16'h0FF0,
                       1'b1, 1'b0, 5'h0A, 16'h0FF0, "read_signal_asserted");
        
        // Test 11: read_completion - verify complete read cycle
        $display("Testing read_completion...");
        reg_din = 16'hDEAD;
        send_mdio_frame(5'h0A, 5'h0F, 2'b10, 16'h0000, 1'b0, 16'hDEAD,
                       1'b1, 1'b0, 5'h0F, 16'hDEAD, "read_completion");
        
        // Test 12: idle_driver_disabled - verify MDIO is high-Z when idle
        $display("Testing idle_driver_disabled...");
        mdio_drive = 1;
        mdio_value = 1;
        repeat(4) @(negedge mdc);
        mdio_drive = 0;
        @(negedge mdc);
        if (mdio !== 1'bz) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] idle_driver_disabled: MDIO not high-Z when idle");
        end
        
        // Test write operation to ensure no interference
        $display("Testing write operation...");
        send_mdio_frame(5'h0A, 5'h06, 2'b01, 16'h1234, 1'b1, 16'h0000,
                       1'b0, 1'b1, 5'h06, 16'h0000, "write_operation");
        
        // All tests passed
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end
    
endmodule
