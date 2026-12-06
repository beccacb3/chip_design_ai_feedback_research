`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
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
    
    // Drive mdio: high-Z when not driving, otherwise drive value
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
    
    // Task to check reset state
    task check_reset_state(input string scenario);
        begin
            // Check register outputs
            if (reg_addr !== 5'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - reg_addr not cleared, got %0d", scenario, reg_addr); end
            if (reg_read !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - reg_read not deasserted", scenario); end
            if (reg_write !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - reg_write not deasserted", scenario); end
            if (reg_dout !== 16'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - reg_dout not cleared", scenario); end
            
            // Check MDIO is high-impedance (not driven)
            if (mdio !== 1'bz)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - MDIO not high-impedance", scenario); end
        end
    endtask
    
    // Task to apply reset and check
    task apply_reset_and_check(input string scenario);
        begin
            // Apply reset
            @(negedge mdc);
            reset = 1;
            @(posedge mdc);
            #1;
            check_reset_state(scenario);
            
            // Hold reset for a few cycles
            repeat (3) @(posedge mdc);
            #1;
            check_reset_state(scenario);
            
            // Release reset
            @(negedge mdc);
            reset = 0;
            @(posedge mdc);
            #1;
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize signals
        reset = 0;
        dev_addr = 5'b0;
        reg_din = 16'b0;
        mdio_drive = 0;
        mdio_value = 0;
        
        // Wait for initial stabilization
        #20;
        
        // Scenario 1: reset_active - basic reset with MDIO idle
        $display("Starting scenario: reset_active");
        mdio_drive = 0;  // MDIO high-Z
        apply_reset_and_check("reset_active");
        
        // Scenario 2: reset_active_mdio_high - reset with MDIO driven high
        $display("Starting scenario: reset_active_mdio_high");
        mdio_drive = 1;
        mdio_value = 1;
        #10;
        apply_reset_and_check("reset_active_mdio_high");
        
        // Scenario 3: reset_active_mdio_low - reset with MDIO driven low
        $display("Starting scenario: reset_active_mdio_low");
        mdio_drive = 1;
        mdio_value = 0;
        #10;
        apply_reset_and_check("reset_active_mdio_low");
        
        // Additional check: reset during active operation
        // Simulate some activity before reset
        $display("Starting scenario: reset_during_activity");
        mdio_drive = 1;
        mdio_value = 1;
        #10;
        
        // Send some preamble bits
        repeat (10) begin
            @(negedge mdc);
            mdio_value = 1;
        end
        
        // Apply reset during activity
        @(negedge mdc);
        reset = 1;
        mdio_drive = 0;  // Release MDIO
        @(posedge mdc);
        #1;
        check_reset_state("reset_during_activity");
        
        // Hold reset
        repeat (3) @(posedge mdc);
        #1;
        check_reset_state("reset_during_activity");
        
        // Release reset
        @(negedge mdc);
        reset = 0;
        @(posedge mdc);
        #1;
        
        // Final check after reset release
        check_reset_state("post_reset_release");
        
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Watchdog timeout
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_WRITE_OPERATION =====
module tb_REQ_WRITE_OPERATION;
    reg __req_done = 1'b0;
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
    
    // Task to send one MDIO bit
    task send_bit(input bit bit_value);
        begin
            @(negedge mdc);
            mdio_drive = 1;
            mdio_value = bit_value;
            @(posedge mdc);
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
            
            // Turnaround
            send_bit(valid_ta1 ? 1 : 0);
            send_bit(valid_ta2 ? 1 : 0);
            
            // Write data (if write opcode)
            if (opcode == 2'b01) begin
                for (int i = 15; i >= 0; i--) send_bit(write_data[i]);
            end
            
            // Release MDIO
            @(negedge mdc);
            mdio_drive = 0;
            #1;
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
            
            // Wait for processing
            repeat (5) @(negedge mdc);
            
            // Check results
            if (expect_success) begin
                if (reg_addr !== reg_addr_val)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Register address mismatch: expected %h, got %h", reg_addr_val, reg_addr); end
                if (!reg_write)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted for successful write"); end
                if (reg_read)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_read asserted during write operation"); end
                if (reg_dout !== write_data)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Data mismatch: expected %h, got %h", write_data, reg_dout); end
            end else begin
                if (reg_write)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write asserted for invalid write operation"); end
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
            
            // Wait for completion
            repeat (10) @(negedge mdc);
            
            // Check MDIO is not driven
            if (mdio !== 1'bz)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] MDIO driver not disabled after write operation"); end
            
            // Verify write completed
            if (!reg_write)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Write operation not completed"); end
            if (reg_dout !== 16'h3C3C)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Data mismatch in write_driver_disabled test"); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ADDRESS_MISMATCH_IGNORE =====
module tb_REQ_ADDRESS_MISMATCH_IGNORE;
    reg __req_done = 1'b0;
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
    
    // Task to send one MDIO bit
    task send_bit(input bit bit_value);
        begin
            @(negedge mdc);
            mdio_drive = 1;
            mdio_value = bit_value;
            @(posedge mdc);
            #1;
        end
    endtask
    
    // Task to send complete MDIO frame with mismatched address
    task send_mismatched_frame(input bit is_read);
        integer i;
        begin
            // Preamble: 32 bits of 1
            for (i = 0; i < 32; i++) begin
                send_bit(1);
            end
            
            // Start of frame: 01
            send_bit(0);
            send_bit(1);
            
            // Operation code: 10 for read, 01 for write
            if (is_read) begin
                send_bit(1);
                send_bit(0);
            end else begin
                send_bit(0);
                send_bit(1);
            end
            
            // PHY address: 5 bits (mismatched - use different from dev_addr)
            send_bit(1); // bit 4
            send_bit(1); // bit 3
            send_bit(1); // bit 2
            send_bit(1); // bit 1
            send_bit(1); // bit 0
            
            // Register address: 5 bits
            send_bit(0);
            send_bit(0);
            send_bit(0);
            send_bit(0);
            send_bit(1);
            
            // Turnaround: 2 bits
            send_bit(1);
            send_bit(1);
            
            // Data: 16 bits (for write) or dummy (for read)
            for (i = 0; i < 16; i++) begin
                send_bit(0);
            end
            
            // Release MDIO
            @(negedge mdc);
            mdio_drive = 0;
        end
    endtask
    
    // Task to check that no control signals are asserted
    task check_no_activity(input string scenario);
        begin
            #10;
            if (reg_read !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s: reg_read asserted on address mismatch", scenario); end
            end
            if (reg_write !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s: reg_write asserted on address mismatch", scenario); end
            end
            if (reg_addr !== 5'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s: reg_addr changed on address mismatch", scenario); end
            end
            if (reg_dout !== 16'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s: reg_dout changed on address mismatch", scenario); end
            end
        end
    endtask
    
    // Task to verify module returns to idle state
    task check_idle_state(input string scenario);
        begin
            // Wait for frame to complete
            #20;
            // Check that module is ready for next frame by sending valid preamble
            // If module is in idle, it should accept next frame
            // We'll verify by checking no unexpected activity
            if (reg_read !== 0 || reg_write !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s: Module not in idle state after mismatch", scenario); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 1;
        mdio_drive = 0;
        mdio_value = 0;
        dev_addr = 5'b00000; // Device address 0
        reg_din = 16'hA5A5;
        
        // Reset sequence
        @(negedge mdc);
        #1;
        reset = 0;
        #10;
        
        // Test 1: PHY address mismatch during read operation
        $display("Test 1: PHY address mismatch during read");
        send_mismatched_frame(1); // Read operation with mismatched address
        check_no_activity("read_mismatch");
        check_idle_state("read_mismatch");
        
        // Test 2: PHY address mismatch during write operation
        $display("Test 2: PHY address mismatch during write");
        send_mismatched_frame(0); // Write operation with mismatched address
        check_no_activity("write_mismatch");
        check_idle_state("write_mismatch");
        
        // Test 3: Verify module still works with correct address after mismatch
        $display("Test 3: Verify module works with correct address after mismatch");
        // Send a valid read frame with correct address
        // Preamble
        for (int i = 0; i < 32; i++) send_bit(1);
        // Start of frame
        send_bit(0);
        send_bit(1);
        // Operation: read (10)
        send_bit(1);
        send_bit(0);
        // PHY address: 00000 (matches dev_addr)
        send_bit(0);
        send_bit(0);
        send_bit(0);
        send_bit(0);
        send_bit(0);
        // Register address: 00001
        send_bit(0);
        send_bit(0);
        send_bit(0);
        send_bit(0);
        send_bit(1);
        // Turnaround
        send_bit(1);
        send_bit(1);
        // Data (dummy for read)
        for (int i = 0; i < 16; i++) send_bit(0);
        
        // Release MDIO
        @(negedge mdc);
        mdio_drive = 0;
        
        // Check that read operation is recognized
        #10;
        if (reg_read !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Module failed to respond to correct address after mismatch"); end
        end
        if (reg_addr !== 5'b00001) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Incorrect register address after mismatch recovery"); end
        end
        
        // Test 4: Verify write operation works after mismatch
        $display("Test 4: Verify write operation works after mismatch");
        // Send a valid write frame with correct address
        // Preamble
        for (int i = 0; i < 32; i++) send_bit(1);
        // Start of frame
        send_bit(0);
        send_bit(1);
        // Operation: write (01)
        send_bit(0);
        send_bit(1);
        // PHY address: 00000 (matches dev_addr)
        send_bit(0);
        send_bit(0);
        send_bit(0);
        send_bit(0);
        send_bit(0);
        // Register address: 00010
        send_bit(0);
        send_bit(0);
        send_bit(0);
        send_bit(1);
        send_bit(0);
        // Turnaround
        send_bit(1);
        send_bit(1);
        // Data: 16'h1234
        send_bit(0);
        send_bit(0);
        send_bit(0);
        send_bit(1);
        send_bit(0);
        send_bit(0);
        send_bit(1);
        send_bit(0);
        send_bit(0);
        send_bit(0);
        send_bit(1);
        send_bit(1);
        send_bit(0);
        send_bit(1);
        send_bit(0);
        send_bit(0);
        
        // Release MDIO
        @(negedge mdc);
        mdio_drive = 0;
        
        // Check that write operation is recognized
        #10;
        if (reg_write !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Module failed to respond to write with correct address after mismatch"); end
        end
        if (reg_addr !== 5'b00010) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Incorrect register address for write after mismatch recovery"); end
        end
        
        // Test 5: Multiple consecutive mismatches
        $display("Test 5: Multiple consecutive mismatches");
        send_mismatched_frame(1); // Read mismatch
        check_no_activity("consecutive_mismatch_1");
        send_mismatched_frame(0); // Write mismatch
        check_no_activity("consecutive_mismatch_2");
        send_mismatched_frame(1); // Read mismatch
        check_no_activity("consecutive_mismatch_3");
        
        // Final check: module should still be functional
        #10;
        if (reg_read !== 0 || reg_write !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Module not idle after consecutive mismatches"); end
        end
        
        $display("PASS: [REQ_ADDRESS_MISMATCH_IGNORE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_FRAME_COUNTER =====
module tb_REQ_FRAME_COUNTER;
    reg __req_done = 1'b0;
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
    
    // Task to send MDIO frame
    task send_mdio_frame;
        input [4:0] phy_addr;
        input [4:0] reg_addr_val;
        input op_read; // 1 for read, 0 for write
        input [15:0] write_data;
        input [15:0] read_data;
        input expect_match;
        input [4:0] expected_reg_addr;
        input expected_read;
        input expected_write;
        input [15:0] expected_dout;
    begin
        // Preamble: 32 ones
        mdio_drive = 1;
        mdio_value = 1;
        repeat(32) @(negedge mdc);
        
        // Start of frame: 01
        mdio_value = 0;
        @(negedge mdc);
        mdio_value = 1;
        @(negedge mdc);
        
        // Operation code: 10 for read, 01 for write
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
        
        // Turnaround (2 bits)
        if (op_read) begin
            // Read: 2 bits high-Z
            mdio_drive = 0;
            @(negedge mdc);
            @(negedge mdc);
        end else begin
            // Write: 2 bits 10
            mdio_value = 1;
            @(negedge mdc);
            mdio_value = 0;
            @(negedge mdc);
        end
        
        // Data phase
        if (op_read) begin
            // Read: sample data from DUT
            mdio_drive = 0;
            for (int i = 15; i >= 0; i--) begin
                @(negedge mdc);
                if (mdio !== read_data[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Read data bit %0d mismatch: expected %b, got %b", i, read_data[i], mdio); end
                end
            end
        end else begin
            // Write: drive data
            mdio_drive = 1;
            for (int i = 15; i >= 0; i--) begin
                mdio_value = write_data[i];
                @(negedge mdc);
            end
        end
        
        // Check outputs after frame
        @(posedge mdc);
        #1;
        if (expect_match) begin
            if (reg_addr !== expected_reg_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Register address mismatch: expected %0d, got %0d", expected_reg_addr, reg_addr); end
            end
            if (reg_read !== expected_read) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Read signal mismatch: expected %b, got %b", expected_read, reg_read); end
            end
            if (reg_write !== expected_write) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Write signal mismatch: expected %b, got %b", expected_write, reg_write); end
            end
            if (op_read && (reg_dout !== expected_dout)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Data out mismatch: expected %h, got %h", expected_dout, reg_dout); end
            end
        end else begin
            if (reg_read !== 0 || reg_write !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Non-matching address should not generate read/write signals"); end
            end
        end
        
        // Return to idle
        mdio_drive = 1;
        mdio_value = 1;
        repeat(2) @(negedge mdc);
    end
    endtask
    
    // Task to check counter behavior with partial frames
    task check_counter_behavior;
        input [4:0] phy_addr;
        input [4:0] reg_addr_val;
        input op_read;
        input [15:0] write_data;
        input [15:0] read_data;
        input [4:0] expected_reg_addr;
        input expected_read;
        input expected_write;
        input [15:0] expected_dout;
    begin
        // Send complete frame and verify
        send_mdio_frame(phy_addr, reg_addr_val, op_read, write_data, read_data, 1, 
                       expected_reg_addr, expected_read, expected_write, expected_dout);
        
        // Verify counter reset after frame completion
        // Send another frame to ensure counter works correctly
        send_mdio_frame(phy_addr, reg_addr_val, op_read, write_data, read_data, 1,
                       expected_reg_addr, expected_read, expected_write, expected_dout);
    end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        reset = 1;
        mdio_drive = 1;
        mdio_value = 1;
        dev_addr = 5'b00001;
        reg_din = 16'hA5A5;
        @(negedge mdc);
        reset = 0;
        @(negedge mdc);
        
        // Test 1: counter_enabled - Normal frame with matching address
        $display("Testing counter_enabled...");
        check_counter_behavior(5'b00001, 5'b00010, 0, 16'h1234, 16'h0000, 5'b00010, 0, 1, 16'h0000);
        
        // Test 2: counter_disabled - Non-matching address should not enable counter
        $display("Testing counter_disabled...");
        send_mdio_frame(5'b00010, 5'b00011, 0, 16'h5678, 16'h0000, 0, 5'b00000, 0, 0, 16'h0000);
        
        // Test 3: preamble_terminal_count - Verify counter reaches 32 during preamble
        $display("Testing preamble_terminal_count...");
        // Send frame with matching address
        send_mdio_frame(5'b00001, 5'b00100, 1, 16'h0000, 16'hABCD, 1, 5'b00100, 1, 0, 16'hABCD);
        
        // Test 4: read_phy_terminal_count - Counter at PHY address phase
        $display("Testing read_phy_terminal_count...");
        send_mdio_frame(5'b00001, 5'b00101, 1, 16'h0000, 16'h1234, 1, 5'b00101, 1, 0, 16'h1234);
        
        // Test 5: write_phy_terminal_count - Counter at PHY address phase for write
        $display("Testing write_phy_terminal_count...");
        send_mdio_frame(5'b00001, 5'b00110, 0, 16'hDEAD, 16'h0000, 1, 5'b00110, 0, 1, 16'h0000);
        
        // Test 6: read_register_terminal_count - Counter at register address phase
        $display("Testing read_register_terminal_count...");
        send_mdio_frame(5'b00001, 5'b00111, 1, 16'h0000, 16'hBEEF, 1, 5'b00111, 1, 0, 16'hBEEF);
        
        // Test 7: write_register_terminal_count - Counter at register address phase for write
        $display("Testing write_register_terminal_count...");
        send_mdio_frame(5'b00001, 5'b01000, 0, 16'hCAFE, 16'h0000, 1, 5'b01000, 0, 1, 16'h0000);
        
        // Test 8: read_data_terminal_count - Counter at data phase for read
        $display("Testing read_data_terminal_count...");
        send_mdio_frame(5'b00001, 5'b01001, 1, 16'h0000, 16'h1357, 1, 5'b01001, 1, 0, 16'h1357);
        
        // Test 9: write_data_terminal_count - Counter at data phase for write
        $display("Testing write_data_terminal_count...");
        send_mdio_frame(5'b00001, 5'b01010, 0, 16'h2468, 16'h0000, 1, 5'b01010, 0, 1, 16'h0000);
        
        // Test counter reset after error condition (non-matching address)
        $display("Testing counter reset on error...");
        send_mdio_frame(5'b00011, 5'b01011, 0, 16'hFFFF, 16'h0000, 0, 5'b00000, 0, 0, 16'h0000);
        
        // Verify counter still works after error
        send_mdio_frame(5'b00001, 5'b01100, 1, 16'h0000, 16'h5A5A, 1, 5'b01100, 1, 0, 16'h5A5A);
        
        $display("PASS: [REQ_FRAME_COUNTER]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module mdio_slave_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_WRITE_OPERATION u_REQ_WRITE_OPERATION();
    tb_REQ_ADDRESS_MISMATCH_IGNORE u_REQ_ADDRESS_MISMATCH_IGNORE();
    tb_REQ_FRAME_COUNTER u_REQ_FRAME_COUNTER();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_WRITE_OPERATION.__req_done && u_REQ_ADDRESS_MISMATCH_IGNORE.__req_done && u_REQ_FRAME_COUNTER.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
