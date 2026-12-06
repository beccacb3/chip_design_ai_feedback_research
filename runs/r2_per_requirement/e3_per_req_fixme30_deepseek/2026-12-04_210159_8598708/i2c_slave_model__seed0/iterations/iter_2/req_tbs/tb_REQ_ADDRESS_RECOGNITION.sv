`timescale 1ns/1ps

module tb_REQ_ADDRESS_RECOGNITION;
    // DUT interface
    logic scl = 1;
    wire sda;
    logic sda_drive = 1'bz;
    
    // Pull-up resistor for I2C bus
    pullup(sda);
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // SDA line control - open-drain style with proper tri-state
    assign sda = (sda_drive === 1'b0) ? 1'b0 : 1'bz;
    
    // Testbench signals
    logic [7:0] expected_sr;
    logic [2:0] expected_bit_cnt;
    
    // Tasks
    task init_bus();
        scl = 1;
        sda_drive = 1'bz;
        #20;
    endtask
    
    task start_condition();
        sda_drive = 1'b0;
        #5;
        scl = 0;
        #5;
    endtask
    
    task stop_condition();
        scl = 0;
        #5;
        sda_drive = 1'b0;
        #5;
        scl = 1;
        #5;
        sda_drive = 1'bz;
        #10;
    endtask
    
    task send_bit(input bit bit_val);
        // Drive SDA low for 0, release for 1
        sda_drive = bit_val ? 1'bz : 1'b0;
        #5;
        scl = 1;
        #10;
        scl = 0;
        #5;
    endtask
    
    task send_byte(input [7:0] byte_val);
        for (int i = 7; i >= 0; i--) begin
            send_bit(byte_val[i]);
        end
    endtask
    
    task check_ack();
        // Release SDA for slave to drive
        sda_drive = 1'bz;
        #5;
        scl = 1;
        #10;
        if (sda !== 0) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Expected ACK from slave");
        end
        scl = 0;
        #5;
    endtask
    
    task check_nack();
        sda_drive = 1'bz;
        #5;
        scl = 1;
        #10;
        if (sda !== 1) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Expected NACK from slave");
        end
        scl = 0;
        #5;
    endtask
    
    task test_address_match_read();
        $display("Testing address match with read operation...");
        init_bus();
        start_condition();
        // Send address 0x20 (7-bit) + R/W=1 (read)
        send_byte(8'b0010_0001);
        check_ack();
        #10; // Allow FSM to settle
        // Verify R/W bit captured
        if (dut.rw !== 1) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] R/W bit not captured correctly for read");
        end
        // Verify state is slave_ack
        if (dut.state !== dut.slave_ack) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] FSM not in slave_ack state after address match");
        end
        // Verify my_adr is asserted
        if (dut.my_adr !== 1) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] my_adr not asserted for matching address");
        end
        stop_condition();
        #10;
    endtask
    
    task test_address_match_write();
        $display("Testing address match with write operation...");
        init_bus();
        start_condition();
        // Send address 0x20 (7-bit) + R/W=0 (write)
        send_byte(8'b0010_0000);
        check_ack();
        #10; // Allow FSM to settle
        // Verify R/W bit captured
        if (dut.rw !== 0) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] R/W bit not captured correctly for write");
        end
        // Verify state is slave_ack
        if (dut.state !== dut.slave_ack) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] FSM not in slave_ack state after address match");
        end
        // Verify my_adr is asserted
        if (dut.my_adr !== 1) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] my_adr not asserted for matching address");
        end
        stop_condition();
        #10;
    endtask
    
    task test_address_mismatch();
        $display("Testing address mismatch...");
        init_bus();
        start_condition();
        // Send address 0x30 (7-bit) + R/W=0 (write) - different from 0x20
        send_byte(8'b0011_0000);
        check_nack();
        #10; // Allow FSM to settle
        // Verify my_adr is not asserted
        if (dut.my_adr !== 0) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] my_adr asserted for non-matching address");
        end
        // Verify state remains idle
        if (dut.state !== dut.idle) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] FSM not in idle state after address mismatch");
        end
        stop_condition();
        #10;
    endtask
    
    task test_address_mismatch_read();
        $display("Testing address mismatch with read operation...");
        init_bus();
        start_condition();
        // Send address 0x30 (7-bit) + R/W=1 (read) - different from 0x20
        send_byte(8'b0011_0001);
        check_nack();
        #10; // Allow FSM to settle
        // Verify my_adr is not asserted
        if (dut.my_adr !== 0) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] my_adr asserted for non-matching address with read");
        end
        // Verify state remains idle
        if (dut.state !== dut.idle) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] FSM not in idle state after address mismatch with read");
        end
        stop_condition();
        #10;
    endtask
    
    task test_address_boundary();
        $display("Testing address boundary conditions...");
        // Test address 0x00
        init_bus();
        start_condition();
        send_byte(8'b0000_0000);
        check_nack();
        stop_condition();
        #10;
        
        // Test address 0x7F (max 7-bit address)
        init_bus();
        start_condition();
        send_byte(8'b1111_1110);
        check_nack();
        stop_condition();
        #10;
    endtask
    
    task test_shift_register();
        $display("Testing shift register behavior...");
        init_bus();
        start_condition();
        // Send address 0x20 (7-bit) + R/W=0 (write)
        send_byte(8'b0010_0000);
        check_ack();
        #10; // Allow FSM to settle
        // Verify shift register contains the address byte
        if (dut.sr !== 8'b0010_0000) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Shift register does not contain correct address byte");
        end
        // Verify bit counter reset
        if (dut.bit_cnt !== 0) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Bit counter not reset after byte transfer");
        end
        stop_condition();
        #10;
    endtask
    
    task test_repeated_start();
        $display("Testing repeated start condition...");
        init_bus();
        start_condition();
        // Send address 0x20 (7-bit) + R/W=0 (write)
        send_byte(8'b0010_0000);
        check_ack();
        #10;
        // Send repeated start
        start_condition();
        // Send address 0x20 (7-bit) + R/W=1 (read)
        send_byte(8'b0010_0001);
        check_ack();
        #10;
        // Verify R/W bit updated to read
        if (dut.rw !== 1) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] R/W bit not updated after repeated start");
        end
        stop_condition();
        #10;
    endtask
    
    task test_ack_drive();
        $display("Testing ACK drive on SDA...");
        init_bus();
        start_condition();
        // Send address 0x20 (7-bit) + R/W=0 (write)
        send_byte(8'b0010_0000);
        // Check that slave drives SDA low during ACK
        sda_drive = 1'bz;
        #5;
        scl = 1;
        #10;
        if (sda !== 0) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Slave did not drive SDA low for ACK");
        end
        scl = 0;
        #5;
        stop_condition();
        #10;
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_ADDRESS_RECOGNITION tests...");
        
        // Run all test scenarios
        test_address_match_read();
        test_address_match_write();
        test_address_mismatch();
        test_address_mismatch_read();
        test_address_boundary();
        test_shift_register();
        test_repeated_start();
        test_ack_drive();
        
        $display("PASS: [REQ_ADDRESS_RECOGNITION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Test timeout");
    end

endmodule
