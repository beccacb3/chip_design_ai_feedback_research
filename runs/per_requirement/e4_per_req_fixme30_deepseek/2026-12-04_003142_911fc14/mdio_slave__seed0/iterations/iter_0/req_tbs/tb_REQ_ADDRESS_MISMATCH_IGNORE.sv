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
                $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s: reg_read asserted on address mismatch", scenario);
            end
            if (reg_write !== 0) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s: reg_write asserted on address mismatch", scenario);
            end
            if (reg_addr !== 5'b0) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s: reg_addr changed on address mismatch", scenario);
            end
            if (reg_dout !== 16'b0) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s: reg_dout changed on address mismatch", scenario);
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
                $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s: Module not in idle state after mismatch", scenario);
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
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Module failed to respond to correct address after mismatch");
        end
        if (reg_addr !== 5'b00001) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Incorrect register address after mismatch recovery");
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
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Module failed to respond to write with correct address after mismatch");
        end
        if (reg_addr !== 5'b00010) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Incorrect register address for write after mismatch recovery");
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
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Module not idle after consecutive mismatches");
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
