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
    
    // Drive mdio: when mdio_drive=1, drive value; else high-Z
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
    
    // Task to send one MDIO bit
    task send_bit(input bit value);
        begin
            @(negedge mdc);
            mdio_drive = 1;
            mdio_value = value;
            @(posedge mdc);
            #1;
        end
    endtask
    
    // Task to send preamble (32 ones)
    task send_preamble;
        integer i;
        begin
            for (i = 0; i < 32; i++) begin
                send_bit(1);
            end
        end
    endtask
    
    // Task to send start bits (01)
    task send_start;
        begin
            send_bit(0);
            send_bit(1);
        end
    endtask
    
    // Task to send operation code (2 bits)
    task send_op(input bit [1:0] op);
        begin
            send_bit(op[1]);
            send_bit(op[0]);
        end
    endtask
    
    // Task to send PHY address (5 bits, MSB first)
    task send_phy_addr(input bit [4:0] addr);
        integer i;
        begin
            for (i = 4; i >= 0; i--) begin
                send_bit(addr[i]);
            end
        end
    endtask
    
    // Task to send register address (5 bits, MSB first)
    task send_reg_addr(input bit [4:0] addr);
        integer i;
        begin
            for (i = 4; i >= 0; i--) begin
                send_bit(addr[i]);
            end
        end
    endtask
    
    // Task to send write data (16 bits, MSB first)
    task send_write_data(input bit [15:0] data);
        integer i;
        begin
            for (i = 15; i >= 0; i--) begin
                send_bit(data[i]);
            end
        end
    endtask
    
    // Task to send turnaround (2 bits)
    task send_turnaround(input bit [1:0] ta);
        begin
            send_bit(ta[1]);
            send_bit(ta[0]);
        end
    endtask
    
    // Task to release MDIO line
    task release_mdio;
        begin
            @(negedge mdc);
            mdio_drive = 0;
            @(posedge mdc);
            #1;
        end
    endtask
    
    // Task to reset DUT
    task reset_dut;
        begin
            reset = 1;
            mdio_drive = 0;
            @(negedge mdc);
            @(negedge mdc);
            reset = 0;
            @(negedge mdc);
            @(negedge mdc);
        end
    endtask
    
    // Task to wait for DUT to process frame
    task wait_for_processing;
        begin
            // Wait for 3 clock cycles to allow state machine to settle
            repeat (3) @(negedge mdc);
            #1;
        end
    endtask
    
    // Task to check phy_add_ok indirectly through reg_read/reg_write
    task check_phy_match(input bit expect_match, input bit is_read);
        begin
            if (is_read) begin
                if (expect_match) begin
                    if (reg_read !== 1'b1)
                        $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] Expected read match, reg_read=%b", reg_read);
                end else begin
                    if (reg_read !== 1'b0)
                        $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] Expected read mismatch, reg_read=%b", reg_read);
                end
            end else begin
                if (expect_match) begin
                    if (reg_write !== 1'b1)
                        $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] Expected write match, reg_write=%b", reg_write);
                end else begin
                    if (reg_write !== 1'b0)
                        $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] Expected write mismatch, reg_write=%b", reg_write);
                end
            end
        end
    endtask
    
    // Test 1: phy_addr_shift - Verify PHY address shifting with non-zero address
    task test_phy_addr_shift;
        begin
            $display("Test: phy_addr_shift");
            reset_dut();
            dev_addr = 5'b10101;
            reg_din = 16'h0000;
            
            // Send write frame with matching address
            send_preamble();
            send_start();
            send_op(2'b01); // Write
            send_phy_addr(5'b10101);
            send_reg_addr(5'b00001);
            send_turnaround(2'b10);
            send_write_data(16'hABCD);
            
            // Wait for DUT to process frame
            wait_for_processing();
            check_phy_match(1'b1, 1'b0);
            if (reg_addr !== 5'b00001)
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift: reg_addr=%b", reg_addr);
        end
    endtask
    
    // Test 2: phy_addr_shift_zero - Verify PHY address shifting with zero address
    task test_phy_addr_shift_zero;
        begin
            $display("Test: phy_addr_shift_zero");
            reset_dut();
            dev_addr = 5'b00000;
            reg_din = 16'h0000;
            
            // Send write frame with zero address
            send_preamble();
            send_start();
            send_op(2'b01); // Write
            send_phy_addr(5'b00000);
            send_reg_addr(5'b00010);
            send_turnaround(2'b10);
            send_write_data(16'h1234);
            
            wait_for_processing();
            check_phy_match(1'b1, 1'b0);
            if (reg_addr !== 5'b00010)
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift_zero: reg_addr=%b", reg_addr);
        end
    endtask
    
    // Test 3: phy_addr_capture_start - Verify capture starts correctly
    task test_phy_addr_capture_start;
        begin
            $display("Test: phy_addr_capture_start");
            reset_dut();
            dev_addr = 5'b01010;
            reg_din = 16'h0000;
            
            // Send write frame with matching address
            send_preamble();
            send_start();
            send_op(2'b01); // Write
            send_phy_addr(5'b01010);
            send_reg_addr(5'b00011);
            send_turnaround(2'b10);
            send_write_data(16'h5678);
            
            wait_for_processing();
            check_phy_match(1'b1, 1'b0);
            if (reg_addr !== 5'b00011)
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_capture_start: reg_addr=%b", reg_addr);
        end
    endtask
    
    // Test 4: read_address_mismatch - Read with mismatched address
    task test_read_address_mismatch;
        begin
            $display("Test: read_address_mismatch");
            reset_dut();
            dev_addr = 5'b10101;
            reg_din = 16'hDEAD;
            
            // Send read frame with mismatched address
            send_preamble();
            send_start();
            send_op(2'b10); // Read
            send_phy_addr(5'b01010);
            send_reg_addr(5'b00100);
            send_turnaround(2'b00);
            release_mdio();
            
            wait_for_processing();
            check_phy_match(1'b0, 1'b1);
        end
    endtask
    
    // Test 5: read_address_match - Read with matching address
    task test_read_address_match;
        begin
            $display("Test: read_address_match");
            reset_dut();
            dev_addr = 5'b10101;
            reg_din = 16'hCAFE;
            
            // Send read frame with matching address
            send_preamble();
            send_start();
            send_op(2'b10); // Read
            send_phy_addr(5'b10101);
            send_reg_addr(5'b00101);
            send_turnaround(2'b00);
            release_mdio();
            
            wait_for_processing();
            check_phy_match(1'b1, 1'b1);
            if (reg_addr !== 5'b00101)
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read_address_match: reg_addr=%b", reg_addr);
        end
    endtask
    
    // Test 6: write_address_mismatch - Write with mismatched address
    task test_write_address_mismatch;
        begin
            $display("Test: write_address_mismatch");
            reset_dut();
            dev_addr = 5'b10101;
            reg_din = 16'h0000;
            
            // Send write frame with mismatched address
            send_preamble();
            send_start();
            send_op(2'b01); // Write
            send_phy_addr(5'b01010);
            send_reg_addr(5'b00110);
            send_turnaround(2'b10);
            send_write_data(16'h9ABC);
            
            wait_for_processing();
            check_phy_match(1'b0, 1'b0);
        end
    endtask
    
    // Test 7: write_address_match - Write with matching address
    task test_write_address_match;
        begin
            $display("Test: write_address_match");
            reset_dut();
            dev_addr = 5'b10101;
            reg_din = 16'h0000;
            
            // Send write frame with matching address
            send_preamble();
            send_start();
            send_op(2'b01); // Write
            send_phy_addr(5'b10101);
            send_reg_addr(5'b00111);
            send_turnaround(2'b10);
            send_write_data(16'h1357);
            
            wait_for_processing();
            check_phy_match(1'b1, 1'b0);
            if (reg_addr !== 5'b00111)
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_address_match: reg_addr=%b", reg_addr);
        end
    endtask
    
    // Test 8: write_phy_capture_start - Verify write PHY capture starts correctly
    task test_write_phy_capture_start;
        begin
            $display("Test: write_phy_capture_start");
            reset_dut();
            dev_addr = 5'b11111;
            reg_din = 16'h0000;
            
            // Send write frame with matching address
            send_preamble();
            send_start();
            send_op(2'b01); // Write
            send_phy_addr(5'b11111);
            send_reg_addr(5'b01000);
            send_turnaround(2'b10);
            send_write_data(16'h2468);
            
            wait_for_processing();
            check_phy_match(1'b1, 1'b0);
            if (reg_addr !== 5'b01000)
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_phy_capture_start: reg_addr=%b", reg_addr);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 0;
        mdio_drive = 0;
        mdio_value = 0;
        dev_addr = 5'b00000;
        reg_din = 16'h0000;
        
        // Wait for initial reset
        #20;
        reset_dut();
        
        // Run all tests
        test_phy_addr_shift();
        test_phy_addr_shift_zero();
        test_phy_addr_capture_start();
        test_read_address_mismatch();
        test_read_address_match();
        test_write_address_mismatch();
        test_write_address_match();
        test_write_phy_capture_start();
        
        // All tests passed
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] Simulation timeout");
    end

endmodule
