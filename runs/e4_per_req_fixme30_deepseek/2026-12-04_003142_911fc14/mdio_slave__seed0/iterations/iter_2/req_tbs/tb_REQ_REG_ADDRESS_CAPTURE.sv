`timescale 1ns/1ps

module tb_REQ_REG_ADDRESS_CAPTURE;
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
    
    // Task to send MDIO frame and check register address
    task send_mdio_frame;
        input [4:0] phy_addr;
        input [4:0] reg_addr_val;
        input [1:0] op_code;
        input [15:0] write_data;
        input is_write;
        input [4:0] expected_reg_addr;
        input string test_name;
        begin
            // Reset state
            @(negedge mdc);
            reset = 1;
            @(negedge mdc);
            reset = 0;
            
            // Send preamble (32 ones)
            mdio_drive = 1;
            mdio_value = 1;
            repeat (32) @(negedge mdc);
            
            // Send start of frame (01)
            mdio_value = 0;
            @(negedge mdc);
            mdio_value = 1;
            @(negedge mdc);
            
            // Send operation code (2 bits)
            mdio_value = op_code[1];
            @(negedge mdc);
            mdio_value = op_code[0];
            @(negedge mdc);
            
            // Send PHY address (5 bits)
            for (int i = 4; i >= 0; i--) begin
                mdio_value = phy_addr[i];
                @(negedge mdc);
            end
            
            // Send register address (5 bits)
            for (int i = 4; i >= 0; i--) begin
                mdio_value = reg_addr_val[i];
                @(negedge mdc);
            end
            
            // Check register address output after settling
            @(posedge mdc);
            #1;
            if (reg_addr !== expected_reg_addr) begin
                $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] %s: reg_addr mismatch. Expected %0d, got %0d", 
                       test_name, expected_reg_addr, reg_addr);
            end
            
            // Send data (16 bits)
            if (is_write) begin
                for (int i = 15; i >= 0; i--) begin
                    mdio_value = write_data[i];
                    @(negedge mdc);
                end
            end else begin
                // For read, release MDIO and let DUT drive
                mdio_drive = 0;
                repeat (16) @(negedge mdc);
            end
            
            // Wait for end of frame
            @(negedge mdc);
            mdio_drive = 1;
            mdio_value = 1;
            @(negedge mdc);
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize signals
        reset = 1;
        mdio_drive = 1;
        mdio_value = 1;
        dev_addr = 5'b00000;
        reg_din = 16'h0000;
        
        // Reset DUT
        @(negedge mdc);
        reset = 1;
        @(negedge mdc);
        reset = 0;
        
        // Test 1: reg_addr_shift - Basic register address shifting
        dev_addr = 5'b00001;
        send_mdio_frame(5'b00001, 5'b00001, 2'b01, 16'h0000, 0, 5'b00001, "reg_addr_shift");
        
        // Test 2: reg_addr_shift_zero - Register address of zero
        send_mdio_frame(5'b00001, 5'b00000, 2'b01, 16'h0000, 0, 5'b00000, "reg_addr_shift_zero");
        
        // Test 3: reg_addr_capture_start - Capture start of register address
        send_mdio_frame(5'b00001, 5'b10000, 2'b01, 16'h0000, 0, 5'b10000, "reg_addr_capture_start");
        
        // Test 4: write_reg_addr_capture_start - Write operation with register address capture
        send_mdio_frame(5'b00001, 5'b10000, 2'b01, 16'hABCD, 1, 5'b10000, "write_reg_addr_capture_start");
        
        // Test 5: read_register_minimum - Read register address 0
        send_mdio_frame(5'b00001, 5'b00000, 2'b10, 16'h0000, 0, 5'b00000, "read_register_minimum");
        
        // Test 6: read_register_intermediate - Read register address 15
        send_mdio_frame(5'b00001, 5'b01111, 2'b10, 16'h0000, 0, 5'b01111, "read_register_intermediate");
        
        // Test 7: read_register_maximum - Read register address 31
        send_mdio_frame(5'b00001, 5'b11111, 2'b10, 16'h0000, 0, 5'b11111, "read_register_maximum");
        
        // Test 8: write_register_minimum - Write register address 0
        send_mdio_frame(5'b00001, 5'b00000, 2'b01, 16'h1234, 1, 5'b00000, "write_register_minimum");
        
        // Test 9: write_register_intermediate - Write register address 15
        send_mdio_frame(5'b00001, 5'b01111, 2'b01, 16'h5678, 1, 5'b01111, "write_register_intermediate");
        
        // Test 10: write_register_maximum - Write register address 31
        send_mdio_frame(5'b00001, 5'b11111, 2'b01, 16'h9ABC, 1, 5'b11111, "write_register_maximum");
        
        // Test 11: non-matching PHY address - reg_addr still captured
        // The register address is shifted in regardless of PHY match
        send_mdio_frame(5'b00010, 5'b01010, 2'b01, 16'h0000, 0, 5'b01010, "non_matching_phy");
        
        // All tests passed
        $display("PASS: [REQ_REG_ADDRESS_CAPTURE]");
        $finish;
    end
    
endmodule
