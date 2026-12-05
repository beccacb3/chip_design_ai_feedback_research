`timescale 1ns/1ps

module tb_REQ_PHY_ADDRESS_CAPTURE;
    // DUT signals
    logic reset;
    logic mdc;
    wire mdio;  // Changed from logic to wire for inout port
    logic [4:0] dev_addr;
    logic [4:0] reg_addr;
    logic reg_read;
    logic reg_write;
    logic [15:0] reg_dout;
    logic [15:0] reg_din;
    
    // Testbench control
    logic mdio_drive;
    logic mdio_out;
    
    // Bidirectional control - continuous assignment on wire
    assign mdio = mdio_drive ? mdio_out : 1'bz;
    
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
    task send_mdio_frame(
        input logic [4:0] phy_addr,
        input logic [4:0] reg_addr_val,
        input logic [1:0] op,
        input logic [15:0] data,
        input logic drive_data
    );
        begin
            // Preamble (32 ones)
            mdio_drive = 1;
            mdio_out = 1;
            repeat (32) @(negedge mdc);
            
            // Start of frame (01)
            mdio_out = 0;
            @(negedge mdc);
            mdio_out = 1;
            @(negedge mdc);
            
            // Operation code (2 bits)
            mdio_out = op[1];
            @(negedge mdc);
            mdio_out = op[0];
            @(negedge mdc);
            
            // PHY address (5 bits)
            for (int i = 4; i >= 0; i--) begin
                mdio_out = phy_addr[i];
                @(negedge mdc);
            end
            
            // Register address (5 bits)
            for (int i = 4; i >= 0; i--) begin
                mdio_out = reg_addr_val[i];
                @(negedge mdc);
            end
            
            // Turnaround (2 bits)
            if (op == 2'b10) begin // Read
                mdio_drive = 0;
                @(negedge mdc);
                @(negedge mdc);
            end else begin // Write
                mdio_out = 1;
                @(negedge mdc);
                mdio_out = 0;
                @(negedge mdc);
            end
            
            // Data (16 bits)
            if (op == 2'b01) begin // Write
                mdio_drive = 1;
                for (int i = 15; i >= 0; i--) begin
                    mdio_out = data[i];
                    @(negedge mdc);
                end
            end else begin // Read
                mdio_drive = 0;
                repeat (16) @(negedge mdc);
            end
            
            // End of frame
            mdio_drive = 1;
            mdio_out = 1;
            @(negedge mdc);
        end
    endtask
    
    // Task to reset DUT
    task reset_dut;
        begin
            reset = 1;
            mdio_drive = 1;
            mdio_out = 1;
            dev_addr = 5'b00000;
            reg_din = 16'h0000;
            repeat (2) @(negedge mdc);
            reset = 0;
            @(negedge mdc);
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        reset = 0;
        mdio_drive = 0;
        dev_addr = 5'b00000;
        reg_din = 16'h0000;
        
        // Test 1: phy_addr_shift - Verify PHY address shifting
        reset_dut();
        dev_addr = 5'b10101;
        send_mdio_frame(5'b10101, 5'b00000, 2'b01, 16'h0000, 1);
        @(posedge mdc);
        #1;
        if (dut.phy_add !== 5'b10101) begin
            $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift - PHY address not captured correctly. Expected 10101, got %05b", dut.phy_add);
        end
        
        // Test 2: phy_addr_shift_zero - Verify zero PHY address
        reset_dut();
        dev_addr = 5'b00000;
        send_mdio_frame(5'b00000, 5'b00000, 2'b01, 16'h0000, 1);
        @(posedge mdc);
        #1;
        if (dut.phy_add !== 5'b00000) begin
            $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift_zero - PHY address not zero. Got %05b", dut.phy_add);
        end
        
        // Test 3: phy_addr_capture_start - Verify capture starts correctly
        reset_dut();
        dev_addr = 5'b01010;
        send_mdio_frame(5'b01010, 5'b00000, 2'b01, 16'h0000, 1);
        @(posedge mdc);
        #1;
        if (dut.phy_add !== 5'b01010) begin
            $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_capture_start - PHY address capture failed. Got %05b", dut.phy_add);
        end
        
        // Test 4: read_address_mismatch - Read with mismatched address
        reset_dut();
        dev_addr = 5'b00001;
        send_mdio_frame(5'b00010, 5'b00000, 2'b10, 16'h0000, 0);
        @(posedge mdc);
        #1;
        if (dut.phy_add_ok !== 0) begin
            $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read_address_mismatch - phy_add_ok should be 0 for mismatched address");
        end
        
        // Test 5: read_address_match - Read with matching address
        reset_dut();
        dev_addr = 5'b00001;
        send_mdio_frame(5'b00001, 5'b00000, 2'b10, 16'h0000, 0);
        @(posedge mdc);
        #1;
        if (dut.phy_add_ok !== 1) begin
            $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read_address_match - phy_add_ok should be 1 for matching address");
        end
        
        // Test 6: write_address_mismatch - Write with mismatched address
        reset_dut();
        dev_addr = 5'b00001;
        send_mdio_frame(5'b00010, 5'b00000, 2'b01, 16'h0000, 1);
        @(posedge mdc);
        #1;
        if (dut.phy_add_ok !== 0) begin
            $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_address_mismatch - phy_add_ok should be 0 for mismatched address");
        end
        
        // Test 7: write_address_match - Write with matching address
        reset_dut();
        dev_addr = 5'b00001;
        send_mdio_frame(5'b00001, 5'b00000, 2'b01, 16'h0000, 1);
        @(posedge mdc);
        #1;
        if (dut.phy_add_ok !== 1) begin
            $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_address_match - phy_add_ok should be 1 for matching address");
        end
        
        // Test 8: write_phy_capture_start - Verify write PHY capture
        reset_dut();
        dev_addr = 5'b11111;
        send_mdio_frame(5'b11111, 5'b00000, 2'b01, 16'h0000, 1);
        @(posedge mdc);
        #1;
        if (dut.phy_add !== 5'b11111) begin
            $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_phy_capture_start - PHY address not captured for write. Got %05b", dut.phy_add);
        end
        
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE]");
        $finish;
    end
    
endmodule
