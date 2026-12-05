`timescale 1ns/1ps

module tb_REQ_PHY_ADDRESS_CAPTURE;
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
    
    // Task to send MDIO frame
    task send_mdio_frame;
        input [4:0] phy_addr;
        input [4:0] reg_addr_val;
        input [1:0] op_code;
        input [15:0] data;
        input drive_data;
        integer i;
        begin
            // Preamble (32 ones)
            for (i = 0; i < 32; i++) begin
                @(negedge mdc);
                mdio_drive = 1;
                mdio_value = 1;
            end
            
            // Start of frame (01)
            @(negedge mdc);
            mdio_value = 0;
            @(negedge mdc);
            mdio_value = 1;
            
            // Operation code (2 bits)
            @(negedge mdc);
            mdio_value = op_code[1];
            @(negedge mdc);
            mdio_value = op_code[0];
            
            // PHY address (5 bits)
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                mdio_value = phy_addr[i];
            end
            
            // Register address (5 bits)
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                mdio_value = reg_addr_val[i];
            end
            
            // Turnaround (2 bits)
            @(negedge mdc);
            mdio_value = 1;
            @(negedge mdc);
            mdio_value = 1;
            
            // Data (16 bits)
            if (drive_data) begin
                for (i = 15; i >= 0; i--) begin
                    @(negedge mdc);
                    mdio_value = data[i];
                end
            end else begin
                // Read operation - release bus
                for (i = 15; i >= 0; i--) begin
                    @(negedge mdc);
                    mdio_drive = 0;
                end
            end
            
            // End of frame - release bus
            @(negedge mdc);
            mdio_drive = 0;
        end
    endtask
    
    // Task to wait for frame completion (64 bits total: 32 preamble + 2 start + 2 op + 5 phy + 5 reg + 2 turn + 16 data)
    task wait_frame_complete;
        begin
            repeat(64) @(negedge mdc);
        end
    endtask
    
    // Task to verify matching address behavior
    task check_address_match;
        input [4:0] expected_reg_addr;
        input is_read;
        begin
            if (is_read) begin
                wait(reg_read == 1);
                #10;
                if (reg_addr !== expected_reg_addr) begin
                    $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] reg_addr mismatch for matching address");
                end
            end else begin
                wait(reg_write == 1);
                #10;
                if (reg_addr !== expected_reg_addr) begin
                    $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] reg_addr mismatch for matching address");
                end
            end
        end
    endtask
    
    // Task to verify mismatched address behavior
    task check_address_mismatch;
        input is_read;
        begin
            // Wait for full frame to complete
            wait_frame_complete();
            #10;
            
            // Check that no operation is initiated
            if (is_read) begin
                if (reg_read !== 0) begin
                    $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read signal asserted for mismatched address");
                end
            end else begin
                if (reg_write !== 0) begin
                    $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write signal asserted for mismatched address");
                end
            end
            
            // Check that reg_addr remains at reset value
            if (reg_addr !== 5'b00000) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] reg_addr changed for mismatched address");
            end
        end
    endtask
    
    // Test 1: phy_addr_shift - Verify address shifting with matching address
    initial begin
        #10;
        reset_dut();
        dev_addr = 5'b10101;
        
        // Send frame with PHY address 10101
        fork
            send_mdio_frame(5'b10101, 5'b00000, 2'b10, 16'h0000, 1);
        join_none
        
        // Check that read operation is initiated
        check_address_match(5'b00000, 1);
        
        // Wait for frame completion
        wait_frame_complete();
        #10;
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift");
    end
    
    // Test 2: phy_addr_shift_zero - Verify zero address
    initial begin
        #200;
        reset_dut();
        dev_addr = 5'b00000;
        
        // Send frame with PHY address 00000
        fork
            send_mdio_frame(5'b00000, 5'b00001, 2'b10, 16'h0000, 1);
        join_none
        
        // Check that read operation is initiated
        check_address_match(5'b00001, 1);
        
        // Wait for frame completion
        wait_frame_complete();
        #10;
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift_zero");
    end
    
    // Test 3: phy_addr_capture_start - Verify capture starts correctly
    initial begin
        #400;
        reset_dut();
        dev_addr = 5'b01010;
        
        // Send frame with PHY address 01010
        fork
            send_mdio_frame(5'b01010, 5'b00010, 2'b10, 16'h0000, 1);
        join_none
        
        // Check that read operation is initiated
        check_address_match(5'b00010, 1);
        
        // Wait for frame completion
        wait_frame_complete();
        #10;
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_capture_start");
    end
    
    // Test 4: read_address_mismatch - Verify no response on mismatch
    initial begin
        #600;
        reset_dut();
        dev_addr = 5'b11111;
        
        // Send frame with different PHY address
        fork
            send_mdio_frame(5'b00000, 5'b00011, 2'b10, 16'h0000, 1);
        join_none
        
        // Check that no read operation is initiated
        check_address_mismatch(1);
        
        #10;
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE] read_address_mismatch");
    end
    
    // Test 5: read_address_match - Verify read operation on match
    initial begin
        #800;
        reset_dut();
        dev_addr = 5'b01100;
        reg_din = 16'hA5A5;
        
        // Send read frame with matching address
        fork
            send_mdio_frame(5'b01100, 5'b00100, 2'b10, 16'h0000, 0);
        join_none
        
        // Check that read operation is initiated
        check_address_match(5'b00100, 1);
        
        // Wait for frame completion
        wait_frame_complete();
        #10;
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE] read_address_match");
    end
    
    // Test 6: write_address_mismatch - Verify no write on mismatch
    initial begin
        #1000;
        reset_dut();
        dev_addr = 5'b10101;
        
        // Send write frame with different PHY address
        fork
            send_mdio_frame(5'b01010, 5'b00101, 2'b01, 16'h1234, 1);
        join_none
        
        // Check that no write operation is initiated
        check_address_mismatch(0);
        
        #10;
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE] write_address_mismatch");
    end
    
    // Test 7: write_address_match - Verify write operation on match
    initial begin
        #1200;
        reset_dut();
        dev_addr = 5'b11001;
        
        // Send write frame with matching address
        fork
            send_mdio_frame(5'b11001, 5'b00110, 2'b01, 16'hABCD, 1);
        join_none
        
        // Check that write operation is initiated
        check_address_match(5'b00110, 0);
        
        // Wait for frame completion
        wait_frame_complete();
        #10;
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE] write_address_match");
    end
    
    // Test 8: write_phy_capture_start - Verify write capture starts correctly
    initial begin
        #1400;
        reset_dut();
        dev_addr = 5'b00111;
        
        // Send write frame with matching address
        fork
            send_mdio_frame(5'b00111, 5'b00111, 2'b01, 16'h55AA, 1);
        join_none
        
        // Check that write operation is initiated
        check_address_match(5'b00111, 0);
        
        // Wait for frame completion
        wait_frame_complete();
        #10;
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE] write_phy_capture_start");
    end
    
    // Final test completion
    initial begin
        #2000;
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #5000;
        $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] Test timeout");
    end

endmodule
