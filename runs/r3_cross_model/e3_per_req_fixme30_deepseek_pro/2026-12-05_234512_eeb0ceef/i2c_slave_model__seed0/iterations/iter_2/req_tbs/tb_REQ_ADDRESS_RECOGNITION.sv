`timescale 1ns / 1ps

module tb_REQ_ADDRESS_RECOGNITION;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal testbench signals
    reg sda_drive;
    reg sda_drive_en;
    wire sda_in;

    // Tri-state buffer for SDA
    assign sda = sda_drive_en ? sda_drive : 1'bz;
    assign sda_in = sda;

    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    localparam CLK_PERIOD = 1000; // 1us period, 500ns half period
    localparam HALF_CLK = CLK_PERIOD / 2;

    // Task to generate SCL pulse (full cycle: low->high->low)
    task automatic scl_pulse;
        begin
            #HALF_CLK scl = 1;
            #HALF_CLK scl = 0;
        end
    endtask

    // Task to generate start condition
    task automatic start_condition;
        begin
            scl = 1;
            sda_drive = 1;
            sda_drive_en = 1;
            #(HALF_CLK/2);
            sda_drive = 0; // SDA high to low while SCL high
            #(HALF_CLK/2);
            scl = 0;
            #HALF_CLK;
        end
    endtask

    // Task to generate stop condition
    task automatic stop_condition;
        begin
            scl = 0;
            sda_drive = 0;
            sda_drive_en = 1;
            #(HALF_CLK/2);
            scl = 1;
            #(HALF_CLK/2);
            sda_drive = 1; // SDA low to high while SCL high
            #(HALF_CLK/2);
            scl = 0;
            sda_drive_en = 0;
            #HALF_CLK;
        end
    endtask

    // Task to send a byte (8 bits) and optionally check ACK
    task automatic send_byte(input [7:0] data, input check_ack);
        integer i;
        begin
            sda_drive_en = 1;
            for (i = 7; i >= 0; i = i - 1) begin
                sda_drive = data[i];
                scl_pulse();
            end
            // Release SDA for ACK bit
            sda_drive_en = 0;
            // Generate 9th clock pulse manually to sample ACK properly
            #HALF_CLK scl = 1;
            #1; // Small delay for stability
            if (check_ack) begin
                if (sda_in !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Expected ACK (SDA low) but got %b", sda_in);
                end
            end
            #HALF_CLK scl = 0;
        end
    endtask

    // Task to read a byte from DUT and send ACK/NACK
    task automatic read_byte(output [7:0] data, input send_ack);
        integer i;
        begin
            sda_drive_en = 0; // Release SDA
            data = 8'h00;
            for (i = 7; i >= 0; i = i - 1) begin
                #HALF_CLK scl = 1;
                #1; // Wait for data to stabilize
                data[i] = sda_in;
                #HALF_CLK scl = 0;
            end
            // Send ACK or NACK
            sda_drive_en = 1;
            if (send_ack)
                sda_drive = 1'b0; // ACK
            else
                sda_drive = 1'b1; // NACK
            scl_pulse();
            sda_drive_en = 0;
        end
    endtask

    // Task to write a single byte to a memory address
    task automatic write_mem(input [7:0] mem_addr, input [7:0] data);
        reg [7:0] addr_byte;
        begin
            start_condition();
            addr_byte = {I2C_ADR, 1'b0}; // Write command
            send_byte(addr_byte, 1);     // Expect ACK for address match
            send_byte(mem_addr, 1);      // Send memory address, expect ACK
            send_byte(data, 1);          // Send data, expect ACK
            stop_condition();
        end
    endtask

    // Task to set memory address pointer (dummy write without data)
    task automatic set_mem_addr(input [7:0] mem_addr);
        reg [7:0] addr_byte;
        begin
            start_condition();
            addr_byte = {I2C_ADR, 1'b0}; // Write command
            send_byte(addr_byte, 1);     // Expect ACK for address match
            send_byte(mem_addr, 1);      // Send memory address, expect ACK
            stop_condition();
        end
    endtask

    // Task to read a single byte from current memory address
    task automatic read_mem(output [7:0] data);
        reg [7:0] addr_byte;
        begin
            start_condition();
            addr_byte = {I2C_ADR, 1'b1}; // Read command
            send_byte(addr_byte, 1);     // Expect ACK for address match
            read_byte(data, 0);          // Read byte, send NACK
            stop_condition();
        end
    endtask

    // Task to initialize testbench
    task automatic init;
        begin
            scl = 0;
            sda_drive = 1;
            sda_drive_en = 0;
            #100;
        end
    endtask

    // Main test sequence
    initial begin
        reg [7:0] read_data;
        reg [7:0] addr_byte;
        reg [7:0] expected_data;

        init();

        // ============================================
        // Test 1: Address Match - Write Operation
        // Verifies: my_adr match, FSM -> slave_ack -> get_mem_adr,
        //           SDA driven low for ACK, data written to memory.
        // ============================================
        $display("Test 1: Address Match - Write Operation");
        write_mem(8'h00, 8'hAA);
        // Verify by reading back
        set_mem_addr(8'h00);
        read_mem(read_data);
        if (read_data !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Test 1: Read back mismatch. Expected 0xAA, got 0x%02h", read_data);
        end
        $display("Test 1 PASSED");

        // ============================================
        // Test 2: Address Match - Read Operation
        // Verifies: my_adr match with R/W=1, FSM -> slave_ack,
        //           SDA driven low for ACK, data read from memory.
        // ============================================
        $display("Test 2: Address Match - Read Operation");
        // Write known data to address 0x01
        write_mem(8'h01, 8'h55);
        // Set memory address pointer to 0x01 before reading
        set_mem_addr(8'h01);
        // Read from address 0x01
        read_mem(read_data);
        if (read_data !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Test 2: Read data mismatch. Expected 0x55, got 0x%02h", read_data);
        end
        $display("Test 2 PASSED");

        // ============================================
        // Test 3: Address Mismatch - No ACK
        // Verifies: my_adr is false, FSM does NOT transition to slave_ack,
        //           SDA remains high (NACK).
        // ============================================
        $display("Test 3: Address Mismatch - No ACK");
        start_condition();
        addr_byte = {7'b010_0000, 1'b0}; // Different address
        // Send 8 bits manually and check NACK on 9th bit
        sda_drive_en = 1;
        for (int i = 7; i >= 0; i = i - 1) begin
            sda_drive = addr_byte[i];
            scl_pulse();
        end
        // Release SDA for ACK bit
        sda_drive_en = 0;
        // 9th clock: SCL high, sample SDA
        #HALF_CLK scl = 1;
        #1;
        if (sda_in !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Test 3: Expected NACK (SDA high) for mismatched address, but got %b", sda_in);
        end
        #HALF_CLK scl = 0;
        stop_condition();
        $display("Test 3 PASSED");

        // ============================================
        // Test 4: Address Match with Repeated Start
        // Verifies: After a stop, a new start with matching address
        //           correctly triggers address recognition and ACK.
        // ============================================
        $display("Test 4: Address Match with Repeated Start");
        // Write data to address 0x02
        write_mem(8'h02, 8'h33);
        // Set memory address pointer to 0x02
        set_mem_addr(8'h02);
        // Read from address 0x02
        read_mem(read_data);
        if (read_data !== 8'h33) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Test 4: Repeated start read data mismatch. Expected 0x33, got 0x%02h", read_data);
        end
        $display("Test 4 PASSED");

        // ============================================
        // Test 5: Address Match - Multiple Bytes Write
        // Verifies: Address recognition followed by multiple data bytes
        //           with ACK after each byte.
        // ============================================
        $display("Test 5: Address Match - Multiple Bytes Write");
        start_condition();
        addr_byte = {I2C_ADR, 1'b0}; // Write
        send_byte(addr_byte, 1);     // ACK for address
        send_byte(8'h03, 1);         // Memory address 0x03, ACK
        send_byte(8'h11, 1);         // Data 0x11, ACK
        send_byte(8'h22, 1);         // Data 0x22, ACK
        send_byte(8'h33, 1);         // Data 0x33, ACK
        stop_condition();

        // Read back to verify first byte at address 0x03
        set_mem_addr(8'h03);
        read_mem(read_data);
        if (read_data !== 8'h11) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Test 5: Multiple write - first byte mismatch. Expected 0x11, got 0x%02h", read_data);
        end
        // Verify second byte at address 0x04
        set_mem_addr(8'h04);
        read_mem(read_data);
        if (read_data !== 8'h22) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Test 5: Multiple write - second byte mismatch. Expected 0x22, got 0x%02h", read_data);
        end
        // Verify third byte at address 0x05
        set_mem_addr(8'h05);
        read_mem(read_data);
        if (read_data !== 8'h33) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Test 5: Multiple write - third byte mismatch. Expected 0x33, got 0x%02h", read_data);
        end
        $display("Test 5 PASSED");

        // ============================================
        // Test 6: Address Match - R/W Bit Sampling
        // Verifies: The LSB of the address byte is correctly captured
        //           as the R/W bit, distinguishing read from write.
        // ============================================
        $display("Test 6: Address Match - R/W Bit Sampling Verification");
        // Write data to address 0x00
        write_mem(8'h00, 8'hAA);
        // Set memory address pointer to 0x00
        set_mem_addr(8'h00);
        // Read from address 0x00
        read_mem(read_data);
        if (read_data !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Test 6: R/W bit test - Read data mismatch. Expected 0xAA, got 0x%02h", read_data);
        end
        $display("Test 6 PASSED");

        // ============================================
        // Test 7: Address Mismatch - Edge Case Address 0x7F
        // Verifies: A completely different 7-bit address does not match.
        // ============================================
        $display("Test 7: Address Mismatch - Edge case with address 0x7F");
        start_condition();
        addr_byte = {7'b111_1111, 1'b0}; // Completely different address
        sda_drive_en = 1;
        for (int i = 7; i >= 0; i = i - 1) begin
            sda_drive = addr_byte[i];
            scl_pulse();
        end
        sda_drive_en = 0;
        #HALF_CLK scl = 1;
        #1;
        if (sda_in !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Test 7: Expected NACK for address 0x7F, but got %b", sda_in);
        end
        #HALF_CLK scl = 0;
        stop_condition();
        $display("Test 7 PASSED");

        // ============================================
        // Test 8: Address Mismatch - Verify NACK with Read Bit
        // Verifies: Mismatched address with R/W=1 also results in NACK.
        // ============================================
        $display("Test 8: Address Mismatch - NACK with Read bit");
        start_condition();
        addr_byte = {7'b010_1010, 1'b1}; // Different address, read
        sda_drive_en = 1;
        for (int i = 7; i >= 0; i = i - 1) begin
            sda_drive = addr_byte[i];
            scl_pulse();
        end
        sda_drive_en = 0;
        #HALF_CLK scl = 1;
        #1;
        if (sda_in !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Test 8: Expected NACK for mismatched read address, but got %b", sda_in);
        end
        #HALF_CLK scl = 0;
        stop_condition();
        $display("Test 8 PASSED");

        // ============================================
        // Test 9: Address Match - Verify ACK is driven low
        // Verifies: On address match, SDA is actively pulled low
        //           during the 9th clock cycle.
        // ============================================
        $display("Test 9: Address Match - Verify ACK driven low");
        start_condition();
        addr_byte = {I2C_ADR, 1'b0}; // Write
        sda_drive_en = 1;
        for (int i = 7; i >= 0; i = i - 1) begin
            sda_drive = addr_byte[i];
            scl_pulse();
        end
        sda_drive_en = 0; // Release SDA
        // 9th clock: SCL high, sample SDA
        #HALF_CLK scl = 1;
        #1;
        if (sda_in !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Test 9: Expected ACK (SDA low) for matching address, but got %b", sda_in);
        end
        #HALF_CLK scl = 0;
        stop_condition();
        $display("Test 9 PASSED");

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_ADDRESS_RECOGNITION]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000000; // 10ms timeout
        $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Simulation timeout");
    end

endmodule
