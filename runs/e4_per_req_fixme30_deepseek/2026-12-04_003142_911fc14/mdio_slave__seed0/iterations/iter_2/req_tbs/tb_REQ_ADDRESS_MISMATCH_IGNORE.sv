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
    
    // Task to release MDIO line
    task release_mdio();
        begin
            @(negedge mdc);
            mdio_drive = 0;
            #1;
        end
    endtask
    
    // Task to send preamble and start of frame
    task send_preamble_start();
        integer i;
        begin
            // Preamble: 32 bits of 1
            for (i = 0; i < 32; i++) begin
                send_bit(1);
            end
            // Start of frame: 01
            send_bit(0);
            send_bit(1);
        end
    endtask
    
    // Task to send operation code
    task send_opcode(input bit is_read);
        begin
            if (is_read) begin
                send_bit(1);
                send_bit(0);
            end else begin
                send_bit(0);
                send_bit(1);
            end
        end
    endtask
    
    // Task to send PHY address
    task send_phy_addr(input [4:0] addr);
        integer i;
        begin
            for (i = 4; i >= 0; i--) begin
                send_bit(addr[i]);
            end
        end
    endtask
    
    // Task to send register address
    task send_reg_addr(input [4:0] addr);
        integer i;
        begin
            for (i = 4; i >= 0; i--) begin
                send_bit(addr[i]);
            end
        end
    endtask
    
    // Task to send turnaround (2 bits)
    task send_turnaround();
        begin
            send_bit(1);
            send_bit(1);
        end
    endtask
    
    // Task to send data bits
    task send_data(input [15:0] data);
        integer i;
        begin
            for (i = 15; i >= 0; i--) begin
                send_bit(data[i]);
            end
        end
    endtask
    
    // Task to send a complete frame with mismatched address
    // Sends complete frame including turnaround and data phases
    task send_mismatched_frame(input bit is_read);
        begin
            send_preamble_start();
            send_opcode(is_read);
            // Send mismatched PHY address (all 1s, dev_addr is 0)
            send_phy_addr(5'b11111);
            // Send register address
            send_reg_addr(5'b00001);
            // Send turnaround
            send_turnaround();
            // Send data phase (all zeros for write, release for read)
            if (is_read) begin
                release_mdio();
            end else begin
                send_data(16'h0000);
                release_mdio();
            end
            // Wait for frame period to complete
            #200;
        end
    endtask
    
    // Task to send a valid frame with correct address
    task send_valid_frame(input bit is_read, input [4:0] reg_addr_val, input [15:0] data);
        begin
            send_preamble_start();
            send_opcode(is_read);
            send_phy_addr(dev_addr);
            send_reg_addr(reg_addr_val);
            send_turnaround();
            if (is_read) begin
                // For read, release MDIO during data phase
                release_mdio();
            end else begin
                send_data(data);
                release_mdio();
            end
            #200;
        end
    endtask
    
    // Task to check no activity after mismatch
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
        #20;
        
        // Test 1: PHY address mismatch during read operation
        $display("Test 1: PHY address mismatch during read");
        send_mismatched_frame(1);
        check_no_activity("read_mismatch");
        
        // Test 2: PHY address mismatch during write operation
        $display("Test 2: PHY address mismatch during write");
        send_mismatched_frame(0);
        check_no_activity("write_mismatch");
        
        // Test 3: Verify module works with correct address after mismatch
        $display("Test 3: Verify module works with correct address after mismatch");
        send_valid_frame(1, 5'b00001, 16'h0000);
        #10;
        if (reg_read !== 1) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Module failed to respond to correct address after mismatch");
        end
        if (reg_addr !== 5'b00001) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Incorrect register address after mismatch recovery");
        end
        
        // Test 4: Verify write operation works after mismatch
        $display("Test 4: Verify write operation works after mismatch");
        send_valid_frame(0, 5'b00010, 16'h1234);
        #10;
        if (reg_write !== 1) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Module failed to respond to write with correct address after mismatch");
        end
        if (reg_addr !== 5'b00010) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Incorrect register address for write after mismatch recovery");
        end
        
        // Test 5: Multiple consecutive mismatches
        $display("Test 5: Multiple consecutive mismatches");
        send_mismatched_frame(1);
        check_no_activity("consecutive_mismatch_1");
        send_mismatched_frame(0);
        check_no_activity("consecutive_mismatch_2");
        send_mismatched_frame(1);
        check_no_activity("consecutive_mismatch_3");
        
        // Final check: module should still be functional
        send_valid_frame(1, 5'b00011, 16'h0000);
        #10;
        if (reg_read !== 1) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Module not functional after consecutive mismatches");
        end
        if (reg_addr !== 5'b00011) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Incorrect register address after consecutive mismatches");
        end
        
        $display("PASS: [REQ_ADDRESS_MISMATCH_IGNORE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Simulation timeout");
    end

endmodule
