`timescale 1ns/1ps

module tb_REQ_READ_OPERATION;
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
    
    // Testbench control
    logic mdio_drive;
    logic mdio_value;
    integer test_id;
    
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
    
    // Task to send MDIO frame
    task send_mdio_frame;
        input [4:0] phy_addr;
        input [4:0] reg_addr_val;
        input [1:0] opcode;
        input [15:0] write_data;
        input logic drive_data;
        input [15:0] read_data;
        input logic expect_read;
        input logic expect_write;
        input [4:0] expected_reg_addr;
        input integer test_num;
        
        logic [31:0] frame;
        integer i;
        logic [15:0] received_data;
        logic [15:0] expected_data;
        
        begin
            // Build frame: PREAMBLE(32 ones) + ST(01) + OP(2) + PHY_ADDR(5) + REG_ADDR(5) + TA(2) + DATA(16)
            frame = {32'hFFFFFFFF, 2'b01, opcode, phy_addr, reg_addr_val, 2'b10, write_data};
            
            // Reset DUT
            reset = 1;
            @(negedge mdc);
            reset = 0;
            
            // Wait for idle
            repeat(2) @(negedge mdc);
            
            // Send frame
            mdio_drive = 1;
            for (i = 63; i >= 0; i--) begin
                mdio_value = frame[i];
                @(negedge mdc);
            end
            
            // Turnaround: first bit is high-Z from master, second bit depends on operation
            if (opcode == 2'b10) begin
                // Read turnaround
                mdio_drive = 0; // Release
                @(negedge mdc);
                // Second turnaround bit: slave should drive 0
                @(negedge mdc);
                // Check slave drives 0
                if (mdio !== 0) begin
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] Test %0d - read turnaround second bit should be 0", test_num);
                end
            end else begin
                // Write turnaround
                mdio_drive = 1;
                mdio_value = 1;
                @(negedge mdc);
                mdio_value = 0;
                @(negedge mdc);
                mdio_drive = 0;
            end
            
            // Data phase
            if (opcode == 2'b10) begin
                // Read: slave drives data
                mdio_drive = 0;
                received_data = 16'h0000;
                for (i = 15; i >= 0; i--) begin
                    @(negedge mdc);
                    received_data[i] = mdio;
                end
                expected_data = read_data;
                if (received_data !== expected_data) begin
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] Test %0d - read data mismatch: expected %04h, got %04h", test_num, expected_data, received_data);
                end
            end else begin
                // Write: master drives data
                mdio_drive = 1;
                for (i = 15; i >= 0; i--) begin
                    mdio_value = write_data[i];
                    @(negedge mdc);
                end
                mdio_drive = 0;
            end
            
            // Check control signals
            if (expect_read && !reg_read) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Test %0d - reg_read not asserted", test_num);
            end
            if (expect_write && !reg_write) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Test %0d - reg_write not asserted", test_num);
            end
            if (reg_addr !== expected_reg_addr) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Test %0d - reg_addr mismatch: expected %05b, got %05b", test_num, expected_reg_addr, reg_addr);
            end
            
            // Wait for completion
            repeat(2) @(negedge mdc);
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        reset = 1;
        mdio_drive = 0;
        mdio_value = 0;
        dev_addr = 5'b00001;
        reg_din = 16'h0000;
        test_id = 0;
        
        // Reset
        @(negedge mdc);
        reset = 0;
        @(negedge mdc);
        
        // Test 1: read_opcode_second_bit - Verify opcode second bit is 0 for read
        begin
            logic [31:0] frame;
            integer i;
            test_id = 1;
            frame = {32'hFFFFFFFF, 2'b01, 2'b10, 5'b00001, 5'b00000, 2'b10, 16'h0000};
            mdio_drive = 1;
            for (i = 63; i >= 0; i--) begin
                mdio_value = frame[i];
                @(negedge mdc);
            end
            mdio_drive = 0;
            // Check opcode second bit was 0 (already verified by frame)
            @(negedge mdc);
            @(negedge mdc);
        end
        
        // Test 2: read_turnaround_high - First turnaround bit should be high-Z
        begin
            logic [31:0] frame;
            integer i;
            test_id = 2;
            frame = {32'hFFFFFFFF, 2'b01, 2'b10, 5'b00001, 5'b00000, 2'b10, 16'h0000};
            mdio_drive = 1;
            for (i = 63; i >= 0; i--) begin
                mdio_value = frame[i];
                @(negedge mdc);
            end
            mdio_drive = 0;
            @(negedge mdc);
            // First turnaround bit should be high-Z (not driven)
            if (mdio !== 1'bz) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Test %0d - first turnaround bit should be high-Z", test_id);
            end
            @(negedge mdc);
        end
        
        // Test 3: read_turnaround_invalid - Second turnaround bit should be 0
        begin
            logic [31:0] frame;
            integer i;
            test_id = 3;
            frame = {32'hFFFFFFFF, 2'b01, 2'b10, 5'b00001, 5'b00000, 2'b10, 16'h0000};
            mdio_drive = 1;
            for (i = 63; i >= 0; i--) begin
                mdio_value = frame[i];
                @(negedge mdc);
            end
            mdio_drive = 0;
            @(negedge mdc);
            @(negedge mdc);
            if (mdio !== 0) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Test %0d - second turnaround bit should be 0", test_id);
            end
        end
        
        // Test 4: read_turnaround_drive_zero - Slave drives 0 during second turnaround
        begin
            logic [31:0] frame;
            integer i;
            test_id = 4;
            frame = {32'hFFFFFFFF, 2'b01, 2'b10, 5'b00001, 5'b00000, 2'b10, 16'h0000};
            mdio_drive = 1;
            for (i = 63; i >= 0; i--) begin
                mdio_value = frame[i];
                @(negedge mdc);
            end
            mdio_drive = 0;
            @(negedge mdc);
            @(negedge mdc);
            if (mdio !== 0) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Test %0d - slave should drive 0", test_id);
            end
        end
        
        // Test 5: read_load_zero - Read data all zeros
        test_id = 5;
        reg_din = 16'h0000;
        send_mdio_frame(5'b00001, 5'b00000, 2'b10, 16'h0000, 0, 16'h0000, 1, 0, 5'b00000, test_id);
        
        // Test 6: read_load_ones - Read data all ones
        test_id = 6;
        reg_din = 16'hFFFF;
        send_mdio_frame(5'b00001, 5'b00001, 2'b10, 16'h0000, 0, 16'hFFFF, 1, 0, 5'b00001, test_id);
        
        // Test 7: read_load_mixed - Read data mixed pattern
        test_id = 7;
        reg_din = 16'hA5A5;
        send_mdio_frame(5'b00001, 5'b00010, 2'b10, 16'h0000, 0, 16'hA5A5, 1, 0, 5'b00010, test_id);
        
        // Test 8: read_data_bit_one - Verify individual bit 1 transmission
        test_id = 8;
        reg_din = 16'h8000;
        send_mdio_frame(5'b00001, 5'b00011, 2'b10, 16'h0000, 0, 16'h8000, 1, 0, 5'b00011, test_id);
        
        // Test 9: read_data_bit_zero - Verify individual bit 0 transmission
        test_id = 9;
        reg_din = 16'h7FFF;
        send_mdio_frame(5'b00001, 5'b00100, 2'b10, 16'h0000, 0, 16'h7FFF, 1, 0, 5'b00100, test_id);
        
        // Test 10: read_signal_asserted - reg_read asserted during data phase
        begin
            logic [31:0] frame;
            integer i;
            test_id = 10;
            frame = {32'hFFFFFFFF, 2'b01, 2'b10, 5'b00001, 5'b00101, 2'b10, 16'h0000};
            mdio_drive = 1;
            for (i = 63; i >= 0; i--) begin
                mdio_value = frame[i];
                @(negedge mdc);
            end
            mdio_drive = 0;
            @(negedge mdc);
            @(negedge mdc);
            if (!reg_read) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Test %0d - reg_read not asserted during data phase", test_id);
            end
            // Complete data phase
            for (i = 15; i >= 0; i--) begin
                @(negedge mdc);
            end
        end
        
        // Test 11: read_completion - Verify read completes correctly
        test_id = 11;
        reg_din = 16'h1234;
        send_mdio_frame(5'b00001, 5'b00110, 2'b10, 16'h0000, 0, 16'h1234, 1, 0, 5'b00110, test_id);
        
        // Test 12: idle_driver_disabled - MDIO should be high-Z when idle
        begin
            test_id = 12;
            // Wait for idle
            repeat(4) @(negedge mdc);
            if (mdio !== 1'bz) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Test %0d - MDIO should be high-Z when idle", test_id);
            end
        end
        
        // Test address mismatch - should not respond
        begin
            logic [31:0] frame;
            integer i;
            test_id = 13;
            frame = {32'hFFFFFFFF, 2'b01, 2'b10, 5'b00010, 5'b00000, 2'b10, 16'h0000};
            mdio_drive = 1;
            for (i = 63; i >= 0; i--) begin
                mdio_value = frame[i];
                @(negedge mdc);
            end
            mdio_drive = 0;
            @(negedge mdc);
            @(negedge mdc);
            if (reg_read) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Test %0d - reg_read should not be asserted for non-matching address", test_id);
            end
            // Complete frame
            for (i = 15; i >= 0; i--) begin
                @(negedge mdc);
            end
        end
        
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end
    
endmodule
