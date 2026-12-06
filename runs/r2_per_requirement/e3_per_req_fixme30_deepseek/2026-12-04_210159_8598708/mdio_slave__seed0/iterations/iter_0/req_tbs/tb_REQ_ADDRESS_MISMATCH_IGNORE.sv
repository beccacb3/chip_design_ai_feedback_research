`timescale 1ns/1ps

module tb_REQ_ADDRESS_MISMATCH_IGNORE;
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
        forever #50 mdc = ~mdc; // 10MHz clock
    end
    
    // Task to send MDIO frame
    task send_mdio_frame;
        input [4:0] phy_addr;
        input [4:0] reg_addr_val;
        input bit is_read;
        input [15:0] write_data;
        input bit expect_response;
        input string test_name;
        
        integer i;
        logic [15:0] read_data;
        logic [31:0] frame;
        
        begin
            // Build frame: PREAMBLE(32) + ST(2) + OP(2) + PHY_ADDR(5) + REG_ADDR(5) + TA(2) + DATA(16)
            // For simplicity, we'll send minimal preamble (32 ones) then frame
            frame = 32'h0;
            
            // Send 32 bits of preamble (all ones)
            for (i = 0; i < 32; i++) begin
                @(negedge mdc);
                mdio_drive = 1;
                mdio_value = 1;
            end
            
            // Send start of frame (01)
            @(negedge mdc);
            mdio_value = 0;
            @(negedge mdc);
            mdio_value = 1;
            
            // Send operation code (10 for read, 01 for write)
            @(negedge mdc);
            mdio_value = is_read ? 1 : 0;
            @(negedge mdc);
            mdio_value = is_read ? 0 : 1;
            
            // Send PHY address (MSB first)
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                mdio_value = phy_addr[i];
            end
            
            // Send register address (MSB first)
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                mdio_value = reg_addr_val[i];
            end
            
            // Turnaround (2 bits)
            if (is_read) begin
                // Read: first TA bit is high-Z, second is driven by slave
                @(negedge mdc);
                mdio_drive = 0; // Release line
                @(negedge mdc);
                // Slave should drive second TA bit (0)
                // Sample after negedge
                #1;
                if (mdio !== 0) begin
                    $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s - TA bit 2 not driven low by slave", test_name);
                end
            end else begin
                // Write: both TA bits driven by master (10)
                @(negedge mdc);
                mdio_drive = 1;
                mdio_value = 1;
                @(negedge mdc);
                mdio_value = 0;
            end
            
            // Data phase
            if (is_read) begin
                // Read data from slave
                mdio_drive = 0;
                read_data = 16'h0;
                for (i = 15; i >= 0; i--) begin
                    @(negedge mdc);
                    #1;
                    read_data[i] = mdio;
                end
                
                if (expect_response) begin
                    // Check read data matches reg_din
                    if (read_data !== reg_din) begin
                        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s - Read data mismatch: expected %h, got %h", 
                               test_name, reg_din, read_data);
                    end
                end
            end else begin
                // Write data to slave
                mdio_drive = 1;
                for (i = 15; i >= 0; i--) begin
                    @(negedge mdc);
                    mdio_value = write_data[i];
                end
            end
            
            // End of frame
            @(negedge mdc);
            mdio_drive = 0;
            
            // Check control signals after frame
            #10;
            if (expect_response) begin
                if (is_read) begin
                    if (!reg_read) begin
                        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s - reg_read not asserted for matching address", test_name);
                    end
                    if (reg_write) begin
                        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s - reg_write asserted for read operation", test_name);
                    end
                end else begin
                    if (!reg_write) begin
                        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s - reg_write not asserted for matching address", test_name);
                    end
                    if (reg_read) begin
                        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s - reg_read asserted for write operation", test_name);
                    end
                end
            end else begin
                // Mismatched address - should not assert any control signals
                if (reg_read || reg_write) begin
                    $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s - Control signals asserted for mismatched address", test_name);
                end
            end
            
            // Check reg_addr
            if (expect_response) begin
                if (reg_addr !== reg_addr_val) begin
                    $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s - reg_addr mismatch: expected %h, got %h", 
                           test_name, reg_addr_val, reg_addr);
                end
            end
        end
    endtask
    
    // Task to reset DUT
    task reset_dut;
        begin
            reset = 1;
            mdio_drive = 0;
            dev_addr = 5'b00000;
            reg_din = 16'h0000;
            @(negedge mdc);
            reset = 0;
            @(negedge mdc);
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize signals
        reset = 0;
        mdio_drive = 0;
        mdio_value = 0;
        dev_addr = 5'b00000;
        reg_din = 16'h0000;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: PHY address mismatch during read
        dev_addr = 5'b01010;
        reg_din = 16'hA5A5;
        send_mdio_frame(5'b01011, 5'b00001, 1, 16'h0000, 0, "phy_addr_mismatch_during_read");
        
        // Verify no data was captured
        #10;
        if (reg_addr !== 5'b00000) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] phy_addr_mismatch_during_read - reg_addr changed");
        end
        
        // Test 2: PHY address mismatch during write
        send_mdio_frame(5'b01011, 5'b00010, 0, 16'h1234, 0, "phy_addr_mismatch_during_write");
        
        // Verify no data was captured
        #10;
        if (reg_addr !== 5'b00000) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] phy_addr_mismatch_during_write - reg_addr changed");
        end
        
        // Test 3: Verify matching address still works after mismatch (read)
        send_mdio_frame(5'b01010, 5'b00011, 1, 16'h0000, 1, "matching_read_after_mismatch");
        
        // Test 4: Verify matching address still works after mismatch (write)
        send_mdio_frame(5'b01010, 5'b00100, 0, 16'h5678, 1, "matching_write_after_mismatch");
        
        // Test 5: Multiple mismatches in sequence
        send_mdio_frame(5'b00001, 5'b00101, 1, 16'h0000, 0, "mismatch_1");
        send_mdio_frame(5'b00010, 5'b00110, 0, 16'h9ABC, 0, "mismatch_2");
        send_mdio_frame(5'b00011, 5'b00111, 1, 16'h0000, 0, "mismatch_3");
        
        // Verify still in idle state
        #10;
        if (reg_read || reg_write) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Control signals asserted after multiple mismatches");
        end
        
        // Test 6: Verify matching address still works after multiple mismatches
        send_mdio_frame(5'b01010, 5'b01000, 1, 16'h0000, 1, "matching_after_multiple_mismatches");
        
        // Test 7: Mismatch with all zeros address
        send_mdio_frame(5'b00000, 5'b01001, 0, 16'hDEAD, 0, "mismatch_all_zeros");
        
        // Test 8: Mismatch with all ones address
        send_mdio_frame(5'b11111, 5'b01010, 1, 16'h0000, 0, "mismatch_all_ones");
        
        // Final check - ensure no control signals are stuck
        #10;
        if (reg_read || reg_write) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Control signals stuck after all tests");
        end
        
        $display("PASS: [REQ_ADDRESS_MISMATCH_IGNORE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Simulation timeout");
    end

endmodule
