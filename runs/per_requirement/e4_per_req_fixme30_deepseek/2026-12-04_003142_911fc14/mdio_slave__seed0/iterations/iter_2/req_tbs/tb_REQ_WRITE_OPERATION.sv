`timescale 1ns/1ps

module tb_REQ_WRITE_OPERATION;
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
    
    // MDIO bidirectional handling
    assign mdio = mdio_drive ? mdio_value : 1'bz;
    
    // Clock generation
    initial begin
        mdc = 0;
        forever #5 mdc = ~mdc;
    end
    
    // Task to send one MDIO bit - drive on posedge, hold through negedge
    task send_bit(input bit bit_value);
        begin
            @(posedge mdc);
            mdio_drive = 1;
            mdio_value = bit_value;
            @(negedge mdc);
            #1;
        end
    endtask
    
    // Task to send complete MDIO frame
    task send_mdio_frame(
        input [4:0] phy_addr,
        input [4:0] reg_addr_val,
        input [1:0] opcode,
        input [15:0] write_data,
        input bit valid_ta1,
        input bit valid_ta2
    );
        begin
            // Preamble (32 ones)
            repeat (32) send_bit(1);
            
            // Start of frame (01)
            send_bit(0);
            send_bit(1);
            
            // Opcode
            send_bit(opcode[1]);
            send_bit(opcode[0]);
            
            // PHY address
            for (int i = 4; i >= 0; i--) send_bit(phy_addr[i]);
            
            // Register address
            for (int i = 4; i >= 0; i--) send_bit(reg_addr_val[i]);
            
            // Turnaround - first bit should be high-impedance for write
            @(posedge mdc);
            mdio_drive = 0;  // Release to high-impedance
            @(negedge mdc);
            #1;
            
            // Second turnaround bit - drive high
            send_bit(valid_ta2 ? 1 : 0);
            
            // Write data (if write opcode)
            if (opcode == 2'b01) begin
                for (int i = 15; i >= 0; i--) send_bit(write_data[i]);
            end
            
            // Release MDIO
            @(posedge mdc);
            mdio_drive = 0;
            @(negedge mdc);
            #1;
        end
    endtask
    
    // Task to wait for reg_write assertion with timeout
    task wait_for_write_complete(input int timeout_cycles);
        int wait_count;
        begin
            wait_count = 0;
            while (!reg_write && wait_count < timeout_cycles) begin
                @(negedge mdc);
                wait_count++;
            end
            if (wait_count >= timeout_cycles)
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Timeout waiting for reg_write assertion");
        end
    endtask
    
    // Task to check write operation
    task check_write_operation(
        input [4:0] phy_addr,
        input [4:0] reg_addr_val,
        input [15:0] write_data,
        input bit valid_ta1,
        input bit valid_ta2,
        input bit expect_success
    );
        begin
            // Reset DUT
            reset = 1;
            @(negedge mdc);
            reset = 0;
            @(negedge mdc);
            
            // Clear expected values
            reg_din = 16'h0000;
            
            // Send frame
            send_mdio_frame(phy_addr, reg_addr_val, 2'b01, write_data, valid_ta1, valid_ta2);
            
            if (expect_success) begin
                // Wait for write completion
                wait_for_write_complete(100);
                
                // Check results after reg_write is asserted
                @(negedge mdc);
                #1;
                
                if (reg_addr !== reg_addr_val)
                    $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Register address mismatch: expected %h, got %h", reg_addr_val, reg_addr);
                if (!reg_write)
                    $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted for successful write");
                if (reg_read)
                    $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_read asserted during write operation");
                if (reg_dout !== write_data)
                    $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Data mismatch: expected %h, got %h", write_data, reg_dout);
            end else begin
                // Wait for potential write completion
                repeat (10) @(negedge mdc);
                #1;
                if (reg_write)
                    $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write asserted for invalid write operation");
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 1;
        mdio_drive = 0;
        mdio_value = 0;
        dev_addr = 5'b00001;
        reg_din = 16'h0000;
        
        // Reset DUT
        @(negedge mdc);
        reset = 0;
        @(negedge mdc);
        
        // Test 1: write_opcode_detected - Basic write operation
        $display("Test: write_opcode_detected");
        check_write_operation(5'b00001, 5'b00001, 16'hABCD, 1, 1, 1);
        
        // Test 2: write_data_shift - Write with specific data pattern
        $display("Test: write_data_shift");
        check_write_operation(5'b00001, 5'b00010, 16'h1234, 1, 1, 1);
        
        // Test 3: write_data_shift_zero - Write with all zeros
        $display("Test: write_data_shift_zero");
        check_write_operation(5'b00001, 5'b00011, 16'h0000, 1, 1, 1);
        
        // Test 4: write_complete - Verify complete write operation
        $display("Test: write_complete");
        check_write_operation(5'b00001, 5'b00100, 16'hFFFF, 1, 1, 1);
        
        // Test 5: write_signal_asserted - Verify reg_write assertion
        $display("Test: write_signal_asserted");
        check_write_operation(5'b00001, 5'b00101, 16'h5555, 1, 1, 1);
        
        // Test 6: write_turnaround_first_bit - Valid first turnaround bit
        $display("Test: write_turnaround_first_bit");
        check_write_operation(5'b00001, 5'b00110, 16'hAAAA, 1, 1, 1);
        
        // Test 7: write_turnaround_second_bit - Valid second turnaround bit
        $display("Test: write_turnaround_second_bit");
        check_write_operation(5'b00001, 5'b00111, 16'h0F0F, 1, 1, 1);
        
        // Test 8: invalid_first_turnaround_bit - Invalid first turnaround bit
        $display("Test: invalid_first_turnaround_bit");
        check_write_operation(5'b00001, 5'b01000, 16'h1234, 0, 1, 0);
        
        // Test 9: invalid_second_turnaround_bit - Invalid second turnaround bit
        $display("Test: invalid_second_turnaround_bit");
        check_write_operation(5'b00001, 5'b01001, 16'h5678, 1, 0, 0);
        
        // Test 10: write_complete_zero - Write complete with zero data
        $display("Test: write_complete_zero");
        check_write_operation(5'b00001, 5'b01010, 16'h0000, 1, 1, 1);
        
        // Test 11: write_complete_ones - Write complete with all ones
        $display("Test: write_complete_ones");
        check_write_operation(5'b00001, 5'b01011, 16'hFFFF, 1, 1, 1);
        
        // Test 12: write_complete_mixed - Write complete with mixed data
        $display("Test: write_complete_mixed");
        check_write_operation(5'b00001, 5'b01100, 16'hA5A5, 1, 1, 1);
        
        // Test 13: write_driver_disabled - Verify MDIO driver disabled after write
        $display("Test: write_driver_disabled");
        begin
            // Reset DUT
            reset = 1;
            @(negedge mdc);
            reset = 0;
            @(negedge mdc);
            
            // Send write frame
            send_mdio_frame(5'b00001, 5'b01101, 2'b01, 16'h3C3C, 1, 1);
            
            // Wait for write completion
            wait_for_write_complete(100);
            
            // Wait additional cycles for driver disable
            repeat (5) @(negedge mdc);
            #1;
            
            // Check MDIO is not driven
            if (mdio !== 1'bz)
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] MDIO driver not disabled after write operation");
            
            // Verify write completed
            if (!reg_write)
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Write operation not completed");
            if (reg_dout !== 16'h3C3C)
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Data mismatch in write_driver_disabled test");
        end
        
        // Test address mismatch
        $display("Test: address_mismatch");
        check_write_operation(5'b00010, 5'b00001, 16'h1234, 1, 1, 0);
        
        // Test different register addresses
        $display("Test: different_reg_addresses");
        check_write_operation(5'b00001, 5'b11111, 16'hDEAD, 1, 1, 1);
        check_write_operation(5'b00001, 5'b00000, 16'hBEEF, 1, 1, 1);
        
        // Test all data patterns
        $display("Test: all_data_patterns");
        check_write_operation(5'b00001, 5'b10000, 16'h8000, 1, 1, 1);
        check_write_operation(5'b00001, 5'b10001, 16'h0001, 1, 1, 1);
        check_write_operation(5'b00001, 5'b10010, 16'hFFFF, 1, 1, 1);
        check_write_operation(5'b00001, 5'b10011, 16'h0000, 1, 1, 1);
        
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Simulation timeout");
    end

endmodule
