`timescale 1ns/1ps

module tb_mdio_slave;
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
        input [1:0] opcode;
        input [15:0] write_data;
        input logic drive_data;
        input logic [15:0] read_data;
        input logic expect_match;
        input [1:0] req_id;
        
        integer i;
        logic [15:0] expected_data;
        logic [4:0] expected_reg_addr;
        logic expected_read, expected_write;
        logic read_asserted;
        
        begin
            // Preamble: 32 ones
            for (i = 0; i < 32; i++) begin
                @(negedge mdc);
                mdio_drive = 1;
                mdio_value = 1;
            end
            
            // Start of frame: 01
            @(negedge mdc);
            mdio_value = 0;
            @(negedge mdc);
            mdio_value = 1;
            
            // Opcode
            @(negedge mdc);
            mdio_value = opcode[1];
            @(negedge mdc);
            mdio_value = opcode[0];
            
            // PHY address (MSB first)
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                mdio_value = phy_addr[i];
            end
            
            // Register address (MSB first)
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                mdio_value = reg_addr_val[i];
            end
            
            if (opcode == 2'b01) begin // Write
                // Turnaround: 2 bits
                @(negedge mdc);
                mdio_value = 1;
                @(negedge mdc);
                mdio_value = 0;
                
                // Write data (MSB first)
                for (i = 15; i >= 0; i--) begin
                    @(negedge mdc);
                    mdio_value = write_data[i];
                end
                
                // Check write operation after data phase
                @(posedge mdc);
                #1;
                if (expect_match) begin
                    if (reg_write !== 1) $fatal(1, "[%0d] FAIL: Write signal not asserted", req_id);
                    if (reg_addr !== reg_addr_val) $fatal(1, "[%0d] FAIL: Register address mismatch", req_id);
                    if (reg_dout !== write_data) $fatal(1, "[%0d] FAIL: Write data mismatch", req_id);
                    if (reg_read !== 0) $fatal(1, "[%0d] FAIL: Read signal asserted during write", req_id);
                end else begin
                    if (reg_write !== 0) $fatal(1, "[%0d] FAIL: Write signal asserted on mismatch", req_id);
                    if (reg_read !== 0) $fatal(1, "[%0d] FAIL: Read signal asserted on mismatch", req_id);
                end
            end else if (opcode == 2'b10) begin // Read
                // Turnaround: 2 bits
                @(negedge mdc);
                mdio_drive = 0; // Release bus
                @(negedge mdc);
                mdio_drive = 0;
                
                // Read data phase - check reg_read is asserted during this phase
                read_asserted = 0;
                
                // Read data (MSB first) - all 16 bits
                for (i = 15; i >= 0; i--) begin
                    @(negedge mdc);
                    if (expect_match) begin
                        mdio_drive = 1;
                        mdio_value = read_data[i];
                    end
                    
                    // Check reg_read at each data bit position
                    @(posedge mdc);
                    #1;
                    if (expect_match) begin
                        if (reg_read === 1) read_asserted = 1;
                        if (reg_addr !== reg_addr_val) $fatal(1, "[%0d] FAIL: Register address mismatch", req_id);
                        if (reg_write !== 0) $fatal(1, "[%0d] FAIL: Write signal asserted during read", req_id);
                    end else begin
                        if (reg_read !== 0) $fatal(1, "[%0d] FAIL: Read signal asserted on mismatch", req_id);
                        if (reg_write !== 0) $fatal(1, "[%0d] FAIL: Write signal asserted on mismatch", req_id);
                    end
                end
                
                // Verify reg_read was asserted at some point during data phase
                if (expect_match && !read_asserted) 
                    $fatal(1, "[%0d] FAIL: Read signal never asserted during data phase", req_id);
                
                // Check reg_read deasserted after data phase
                @(posedge mdc);
                #1;
                if (expect_match) begin
                    if (reg_read !== 0) $fatal(1, "[%0d] FAIL: Read signal not deasserted after data phase", req_id);
                end
            end
            
            // End of frame
            @(negedge mdc);
            mdio_drive = 0;
        end
    endtask
    
    // Task to check reset behavior
    task check_reset;
        input logic mdio_state;
        input [1:0] req_id;
        begin
            reset = 1;
            mdio_drive = 1;
            mdio_value = mdio_state;
            @(posedge mdc);
            #1;
            if (reg_read !== 0) $fatal(1, "[%0d] FAIL: reg_read not cleared on reset", req_id);
            if (reg_write !== 0) $fatal(1, "[%0d] FAIL: reg_write not cleared on reset", req_id);
            if (reg_addr !== 5'b0) $fatal(1, "[%0d] FAIL: reg_addr not cleared on reset", req_id);
            if (reg_dout !== 16'b0) $fatal(1, "[%0d] FAIL: reg_dout not cleared on reset", req_id);
            reset = 0;
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize
        reset = 0;
        mdio_drive = 0;
        dev_addr = 5'b01010;
        reg_din = 16'hA5A5;
        
        // Wait for reset
        @(posedge mdc);
        #1;
        
        // [REQ_RESET] Reset tests
        check_reset(0, 0);
        check_reset(1, 1);
        check_reset(0, 2);
        
        // [REQ_PREAMBLE_DETECTION] Test preamble and start sequence
        // Test with valid preamble
        send_mdio_frame(5'b01010, 5'b00001, 2'b10, 16'h0000, 1, 16'hA5A5, 1, 3);
        
        // [REQ_PHY_ADDRESS_CAPTURE] Test PHY address capture
        send_mdio_frame(5'b01010, 5'b00010, 2'b01, 16'h1234, 0, 16'h0000, 1, 4);
        
        // [REQ_REG_ADDRESS_CAPTURE] Test register address capture
        send_mdio_frame(5'b01010, 5'b11111, 2'b10, 16'h0000, 1, 16'hA5A5, 1, 5);
        
        // [REQ_READ_OPERATION] Test read operations
        send_mdio_frame(5'b01010, 5'b00000, 2'b10, 16'h0000, 1, 16'h0000, 1, 6);
        send_mdio_frame(5'b01010, 5'b00001, 2'b10, 16'h0000, 1, 16'hFFFF, 1, 7);
        send_mdio_frame(5'b01010, 5'b00010, 2'b10, 16'h0000, 1, 16'hA5A5, 1, 8);
        
        // [REQ_WRITE_OPERATION] Test write operations
        send_mdio_frame(5'b01010, 5'b00000, 2'b01, 16'h0000, 0, 16'h0000, 1, 9);
        send_mdio_frame(5'b01010, 5'b00001, 2'b01, 16'hFFFF, 0, 16'h0000, 1, 10);
        send_mdio_frame(5'b01010, 5'b00010, 2'b01, 16'hA5A5, 0, 16'h0000, 1, 11);
        
        // [REQ_ADDRESS_MISMATCH_IGNORE] Test address mismatch
        send_mdio_frame(5'b00000, 5'b00001, 2'b10, 16'h0000, 1, 16'hA5A5, 0, 12);
        send_mdio_frame(5'b11111, 5'b00010, 2'b01, 16'h1234, 0, 16'h0000, 0, 13);
        
        // [REQ_FRAME_COUNTER] Test frame counter behavior
        // Test with different register addresses
        send_mdio_frame(5'b01010, 5'b00011, 2'b10, 16'h0000, 1, 16'hA5A5, 1, 14);
        send_mdio_frame(5'b01010, 5'b00100, 2'b01, 16'hABCD, 0, 16'h0000, 1, 15);
        
        // Test read with all ones data
        send_mdio_frame(5'b01010, 5'b00101, 2'b10, 16'h0000, 1, 16'hFFFF, 1, 16);
        
        // Test write with all zeros
        send_mdio_frame(5'b01010, 5'b00110, 2'b01, 16'h0000, 0, 16'h0000, 1, 17);
        
        // Test read with mixed data
        send_mdio_frame(5'b01010, 5'b00111, 2'b10, 16'h0000, 1, 16'h5A5A, 1, 18);
        
        // Test write with mixed data
        send_mdio_frame(5'b01010, 5'b01000, 2'b01, 16'hA5A5, 0, 16'h0000, 1, 19);
        
        // Test maximum register address
        send_mdio_frame(5'b01010, 5'b11111, 2'b10, 16'h0000, 1, 16'hA5A5, 1, 20);
        send_mdio_frame(5'b01010, 5'b11111, 2'b01, 16'hFFFF, 0, 16'h0000, 1, 21);
        
        // Test minimum register address
        send_mdio_frame(5'b01010, 5'b00000, 2'b10, 16'h0000, 1, 16'hA5A5, 1, 22);
        send_mdio_frame(5'b01010, 5'b00000, 2'b01, 16'h0000, 0, 16'h0000, 1, 23);
        
        // Test intermediate register address
        send_mdio_frame(5'b01010, 5'b01010, 2'b10, 16'h0000, 1, 16'hA5A5, 1, 24);
        send_mdio_frame(5'b01010, 5'b01010, 2'b01, 16'h1234, 0, 16'h0000, 1, 25);
        
        // Test write with all ones
        send_mdio_frame(5'b01010, 5'b01011, 2'b01, 16'hFFFF, 0, 16'h0000, 1, 26);
        
        // Test read with all zeros
        send_mdio_frame(5'b01010, 5'b01100, 2'b10, 16'h0000, 1, 16'h0000, 1, 27);
        
        // Test write with all zeros
        send_mdio_frame(5'b01010, 5'b01101, 2'b01, 16'h0000, 0, 16'h0000, 1, 28);
        
        // Test read with mixed data
        send_mdio_frame(5'b01010, 5'b01110, 2'b10, 16'h0000, 1, 16'hA5A5, 1, 29);
        
        // Test write with mixed data
        send_mdio_frame(5'b01010, 5'b01111, 2'b01, 16'h5A5A, 0, 16'h0000, 1, 30);
        
        // Test address mismatch during read
        send_mdio_frame(5'b00001, 5'b00001, 2'b10, 16'h0000, 1, 16'hA5A5, 0, 31);
        
        // Test address mismatch during write
        send_mdio_frame(5'b00010, 5'b00010, 2'b01, 16'h1234, 0, 16'h0000, 0, 32);
        
        // Test PHY address with zeros
        send_mdio_frame(5'b00000, 5'b00001, 2'b10, 16'h0000, 1, 16'hA5A5, 0, 33);
        
        // Test PHY address with ones
        send_mdio_frame(5'b11111, 5'b00010, 2'b01, 16'h1234, 0, 16'h0000, 0, 34);
        
        // Test write with all ones data
        send_mdio_frame(5'b01010, 5'b10000, 2'b01, 16'hFFFF, 0, 16'h0000, 1, 35);
        
        // Test read with all ones data
        send_mdio_frame(5'b01010, 5'b10001, 2'b10, 16'h0000, 1, 16'hFFFF, 1, 36);
        
        // Test write with all zeros data
        send_mdio_frame(5'b01010, 5'b10010, 2'b01, 16'h0000, 0, 16'h0000, 1, 37);
        
        // Test read with all zeros data
        send_mdio_frame(5'b01010, 5'b10011, 2'b10, 16'h0000, 1, 16'h0000, 1, 38);
        
        // Test write with mixed data
        send_mdio_frame(5'b01010, 5'b10100, 2'b01, 16'hA5A5, 0, 16'h0000, 1, 39);
        
        // Test read with mixed data
        send_mdio_frame(5'b01010, 5'b10101, 2'b10, 16'h0000, 1, 16'h5A5A, 1, 40);
        
        // Test write with alternating bits
        send_mdio_frame(5'b01010, 5'b10110, 2'b01, 16'hAAAA, 0, 16'h0000, 1, 41);
        
        // Test read with alternating bits
        send_mdio_frame(5'b01010, 5'b10111, 2'b10, 16'h0000, 1, 16'h5555, 1, 42);
        
        // Test write with single bit set
        send_mdio_frame(5'b01010, 5'b11000, 2'b01, 16'h8000, 0, 16'h0000, 1, 43);
        
        // Test read with single bit set
        send_mdio_frame(5'b01010, 5'b11001, 2'b10, 16'h0000, 1, 16'h0001, 1, 44);
        
        // Test write with single bit clear
        send_mdio_frame(5'b01010, 5'b11010, 2'b01, 16'h7FFF, 0, 16'h0000, 1, 45);
        
        // Test read with single bit clear
        send_mdio_frame(5'b01010, 5'b11011, 2'b10, 16'h0000, 1, 16'hFFFE, 1, 46);
        
        // Test write with random data
        send_mdio_frame(5'b01010, 5'b11100, 2'b01, 16'hBEEF, 0, 16'h0000, 1, 47);
        
        // Test read with random data
        send_mdio_frame(5'b01010, 5'b11101, 2'b10, 16'h0000, 1, 16'hCAFE, 1, 48);
        
        // Test write with data 0x1234
        send_mdio_frame(5'b01010, 5'b11110, 2'b01, 16'h1234, 0, 16'h0000, 1, 49);
        
        // Test read with data 0x5678
        send_mdio_frame(5'b01010, 5'b11111, 2'b10, 16'h0000, 1, 16'h5678, 1, 50);
        
        // Final check - verify no unexpected signals
        @(posedge mdc);
        #1;
        if (reg_read !== 0) $fatal(1, "[REQ_FRAME_COUNTER] FAIL: reg_read not cleared after frame");
        if (reg_write !== 0) $fatal(1, "[REQ_FRAME_COUNTER] FAIL: reg_write not cleared after frame");
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
endmodule
