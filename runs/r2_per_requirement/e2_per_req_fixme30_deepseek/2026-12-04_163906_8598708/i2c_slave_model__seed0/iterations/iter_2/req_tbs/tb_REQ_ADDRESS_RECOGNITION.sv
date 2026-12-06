`timescale 1ns/1ps

module tb_REQ_ADDRESS_RECOGNITION;
    // DUT signals
    logic scl = 1'b1;
    logic sda_drive = 1'b1;
    wire sda;
    
    // Pull-up resistor model for I2C bus
    pullup(sda);
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // SDA line with pull-up
    assign sda = sda_drive;
    
    // I2C timing parameters
    localparam T_HALF = 5;
    localparam T_SETTLE = 10;  // Additional settle time for SDA
    
    // Task: generate start condition
    task start_condition();
        sda_drive = 1'b1;
        #T_HALF;
        scl = 1'b1;
        #T_HALF;
        sda_drive = 1'b0;
        #T_HALF;
        scl = 1'b0;
        #T_HALF;
    endtask
    
    // Task: generate stop condition
    task stop_condition();
        sda_drive = 1'b0;
        #T_HALF;
        scl = 1'b1;
        #T_HALF;
        sda_drive = 1'b1;
        #T_HALF;
        scl = 1'b0;
        #T_HALF;
    endtask
    
    // Task: send one byte (MSB first)
    task send_byte(input [7:0] data);
        for (int i = 7; i >= 0; i--) begin
            sda_drive = data[i];
            #T_HALF;
            scl = 1'b1;
            #T_HALF;
            scl = 1'b0;
            #T_HALF;
        end
    endtask
    
    // Task: check ACK (expect sda low after 9th clock)
    task check_ack(input string scenario);
        sda_drive = 1'bz;  // Release SDA for slave to drive
        #T_SETTLE;         // Allow slave to drive SDA low
        scl = 1'b1;
        #1;                // Small delay to avoid race
        if (sda !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] %s: Expected ACK (SDA low), got SDA=%b", scenario, sda);
        end
        scl = 1'b0;
        #T_HALF;
        sda_drive = 1'b1;
        #T_SETTLE;  // Ensure SDA returns high
    endtask
    
    // Task: check NACK (expect sda high after 9th clock)
    task check_nack(input string scenario);
        sda_drive = 1'bz;  // Release SDA for slave to drive
        #T_SETTLE;         // Allow SDA to settle high via pull-up
        scl = 1'b1;
        #1;                // Small delay to avoid race
        if (sda !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] %s: Expected NACK (SDA high), got SDA=%b", scenario, sda);
        end
        scl = 1'b0;
        #T_HALF;
        sda_drive = 1'b1;
        #T_SETTLE;  // Ensure SDA returns high
    endtask
    
    // Task: send address byte and check response
    task test_address(input [7:0] addr_byte, input bit expect_ack, input string scenario);
        start_condition();
        send_byte(addr_byte);
        if (expect_ack)
            check_ack(scenario);
        else
            check_nack(scenario);
        stop_condition();
        #T_SETTLE;  // Ensure bus is idle before next test
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        sda_drive = 1'b1;
        scl = 1'b1;
        #100;
        
        // Test 1: Address match with write operation (R/W=0)
        // Address = 0x10 (7'b001_0000), R/W=0 -> byte = 0x20
        test_address(8'h20, 1'b1, "address_match_write");
        
        // Test 2: Address match with read operation (R/W=1)
        // Address = 0x10 (7'b001_0000), R/W=1 -> byte = 0x21
        test_address(8'h21, 1'b1, "address_match_read");
        
        // Test 3: Address mismatch
        // Address = 0x11 (7'b001_0001), R/W=0 -> byte = 0x22
        test_address(8'h22, 1'b0, "address_mismatch");
        
        // Test 4: Another mismatch with different address
        // Address = 0x00, R/W=1 -> byte = 0x01
        test_address(8'h01, 1'b0, "address_mismatch_zero");
        
        // Test 5: Boundary address match (0x10 with R/W=0)
        test_address(8'h20, 1'b1, "address_match_boundary");
        
        // Test 6: Address match with all ones in address (0x7F)
        // Address = 0x7F, R/W=0 -> byte = 0xFE
        test_address(8'hFE, 1'b0, "address_mismatch_max");
        
        // Test 7: Address match with all zeros in address (0x00)
        // Address = 0x00, R/W=0 -> byte = 0x00
        test_address(8'h00, 1'b0, "address_mismatch_zero_addr");
        
        // Test 8: Verify address match with R/W=1 again
        test_address(8'h21, 1'b1, "address_match_read_again");
        
        $display("PASS: [REQ_ADDRESS_RECOGNITION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Simulation timeout");
    end

endmodule
