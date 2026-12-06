module tb_REQ_SDA_OUTPUT_CONTROL;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal DUT signal access (for checking sda_o)
    // We need to probe the internal sda_o signal to verify SDA output control.
    // Since we cannot modify the DUT, we use hierarchical access.
    // Note: Icarus Verilog supports hierarchical access with -g2012.
    wire sda_o_internal;
    assign sda_o_internal = tb_REQ_SDA_OUTPUT_CONTROL.dut.sda_o;

    // Pull-up resistor model for SDA line
    // SDA is high when not driven low by DUT or testbench
    reg tb_sda_drive;
    reg tb_sda_value;
    assign sda = tb_sda_drive ? tb_sda_value : 1'bz;
    // Weak pull-up
    pullup(sda);

    // Instantiate DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    localparam CLK_PERIOD = 100; // 100 time units per half cycle
    integer i;

    // Task to generate SCL pulses
    task scl_pulse;
        input integer num_pulses;
        integer j;
        begin
            for (j = 0; j < num_pulses; j = j + 1) begin
                #(CLK_PERIOD/2) scl = 1'b1;
                #(CLK_PERIOD/2) scl = 1'b0;
            end
        end
    endtask

    // Task to generate start condition
    task start_condition;
        begin
            scl = 1'b1;
            tb_sda_drive = 1'b1;
            tb_sda_value = 1'b1;
            #(CLK_PERIOD/2);
            tb_sda_value = 1'b0;
            #(CLK_PERIOD/2);
            scl = 1'b0;
            #(CLK_PERIOD/2);
        end
    endtask

    // Task to generate stop condition
    task stop_condition;
        begin
            scl = 1'b0;
            tb_sda_drive = 1'b1;
            tb_sda_value = 1'b0;
            #(CLK_PERIOD/2);
            scl = 1'b1;
            #(CLK_PERIOD/2);
            tb_sda_value = 1'b1;
            #(CLK_PERIOD/2);
            scl = 1'b0;
            tb_sda_drive = 1'b0; // Release SDA
            #(CLK_PERIOD/2);
        end
    endtask

    // Task to send a byte (MSB first) and optionally check ack
    task send_byte;
        input [7:0] data;
        input check_ack; // 1 to check ack, 0 to ignore
        integer k;
        begin
            for (k = 7; k >= 0; k = k - 1) begin
                tb_sda_drive = 1'b1;
                tb_sda_value = data[k];
                scl_pulse(1);
            end
            // Release SDA for ack bit
            tb_sda_drive = 1'b0;
            // 9th clock pulse
            scl_pulse(1);
            if (check_ack) begin
                // After falling edge of 9th SCL, check SDA is low (ack)
                // Wait a bit for DUT to drive
                #1;
                if (sda !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Expected ACK (SDA low) but got %b", sda);
                end
            end
        end
    endtask

    // Task to read a byte from DUT (master reads)
    task read_byte;
        output [7:0] data;
        input send_ack; // 1 to send ack, 0 to send nack
        integer k;
        begin
            data = 8'h00;
            for (k = 7; k >= 0; k = k - 1) begin
                tb_sda_drive = 1'b0; // Release SDA, DUT drives
                #(CLK_PERIOD/2) scl = 1'b1;
                #(CLK_PERIOD/4); // Wait for data to be stable
                data[k] = sda;
                #(CLK_PERIOD/4);
                scl = 1'b0;
                #(CLK_PERIOD/2);
            end
            // Send ack/nack
            tb_sda_drive = 1'b1;
            tb_sda_value = send_ack ? 1'b0 : 1'b1;
            scl_pulse(1);
            tb_sda_drive = 1'b0;
        end
    endtask

    // Task to perform a write transaction to a specific memory address
    task write_mem;
        input [7:0] mem_addr;
        input [7:0] data;
        begin
            start_condition();
            // Send device address + write bit (0)
            send_byte({I2C_ADR, 1'b0}, 1);
            // Send memory address
            send_byte(mem_addr, 1);
            // Send data
            send_byte(data, 1);
            stop_condition();
        end
    endtask

    // Task to perform a read transaction from a specific memory address
    task read_mem;
        input [7:0] mem_addr;
        output [7:0] data;
        begin
            start_condition();
            // Send device address + write bit (0) to set memory address
            send_byte({I2C_ADR, 1'b0}, 1);
            // Send memory address
            send_byte(mem_addr, 1);
            // Repeated start or stop+start? Spec says start condition again.
            // Actually, typical I2C read: start, dev_addr+write, mem_addr, repeated start, dev_addr+read, data, nack, stop.
            // But the DUT spec: "Upon detecting a start condition, the module shifts incoming bits... After receiving 8 bits... if match, acknowledges."
            // It seems the DUT expects a new start for read after setting mem address.
            // Let's do stop then start, or repeated start. We'll do stop then start to be safe.
            stop_condition();
            start_condition();
            // Send device address + read bit (1)
            send_byte({I2C_ADR, 1'b1}, 1);
            // Read data byte
            read_byte(data, 0); // Send NACK after reading
            stop_condition();
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        scl = 1'b0;
        tb_sda_drive = 1'b0;
        tb_sda_value = 1'b0;

        // Wait for initial stabilization
        #100;

        // ------------------------------------------------------------
        // Test 1: SDA driven low when sda_o is 0 (ACK scenario)
        // ------------------------------------------------------------
        $display("Test 1: SDA driven low during ACK");

        // Perform a write to put DUT in a state where it will ACK
        // Write to memory address 0 with data 0xAA
        write_mem(8'h00, 8'hAA);

        // Now start a new transaction to observe ACK
        start_condition();
        // Send device address + write
        // We'll send the address and check that SDA is driven low for ACK
        // The send_byte task already checks ACK, but we want to explicitly
        // verify sda_o is 0 during the ACK bit.
        // We'll do it manually for this test.

        // Send 7 address bits + write bit
        for (i = 7; i >= 0; i = i - 1) begin
            tb_sda_drive = 1'b1;
            tb_sda_value = {I2C_ADR, 1'b0}[i];
            scl_pulse(1);
        end
        // Release SDA for ACK
        tb_sda_drive = 1'b0;
        // Wait for DUT to drive ACK
        // SCL low, then high, then low
        #(CLK_PERIOD/2) scl = 1'b1;
        #(CLK_PERIOD/4); // Wait for DUT to drive SDA low
        // Check sda_o is 0
        if (sda_o_internal !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o expected 0 during ACK, got %b", sda_o_internal);
        end
        // Check SDA line is low
        if (sda !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA expected low during ACK, got %b", sda);
        end
        #(CLK_PERIOD/4);
        scl = 1'b0;
        #(CLK_PERIOD/2);

        // Complete the transaction to avoid hanging state
        // Send dummy memory address and data, then stop
        send_byte(8'h00, 1);
        send_byte(8'h00, 1);
        stop_condition();

        $display("Test 1 PASSED");

        // ------------------------------------------------------------
        // Test 2: SDA released (high-impedance) when sda_o is 1
        // ------------------------------------------------------------
        $display("Test 2: SDA released when sda_o is 1");

        // We need to get the DUT into a state where sda_o is 1 and it is not driving SDA.
        // This happens when the DUT is idle or when it is receiving data (master drives).
        // Let's check after a stop condition, DUT should be idle and sda_o should be 1.
        // Also during data reception, sda_o should be 1.

        // After stop, DUT is idle. Check sda_o is 1 and SDA is not driven low by DUT.
        // We can check by forcing SDA high externally and seeing if DUT pulls it low.
        // If sda_o is 1, DUT should not pull SDA low.

        // First, ensure DUT is idle after stop
        stop_condition();
        #100;

        // Check sda_o is 1
        if (sda_o_internal !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o expected 1 in idle, got %b", sda_o_internal);
        end

        // Drive SDA high externally
        tb_sda_drive = 1'b1;
        tb_sda_value = 1'b1;
        #10;
        // Check SDA is high (not pulled low by DUT)
        if (sda !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA expected high when sda_o=1 and external drive high, got %b", sda);
        end

        // Drive SDA low externally
        tb_sda_value = 1'b0;
        #10;
        // Check SDA is low (DUT not fighting)
        if (sda !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA expected low when sda_o=1 and external drive low, got %b", sda);
        end

        // Release external drive, SDA should float high due to pull-up
        tb_sda_drive = 1'b0;
        #10;
        if (sda !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA expected high (pull-up) when sda_o=1 and no drive, got %b", sda);
        end

        $display("Test 2 PASSED");

        // ------------------------------------------------------------
        // Test 3: SDA driven low during data transmission (read operation)
        // ------------------------------------------------------------
        $display("Test 3: SDA driven low during data read (sending 0 bits)");

        // Write known data to memory
        write_mem(8'h01, 8'h55); // 01010101

        // Read from that memory address
        // We'll manually do the read to observe sda_o during data bits
        start_condition();
        send_byte({I2C_ADR, 1'b0}, 1); // Write device address
        send_byte(8'h01, 1); // Memory address
        stop_condition();
        start_condition();
        send_byte({I2C_ADR, 1'b1}, 1); // Read device address

        // Now DUT will send data byte 0x55 (MSB first: 0,1,0,1,0,1,0,1)
        // We'll read each bit and check sda_o and SDA line
        for (i = 7; i >= 0; i = i - 1) begin
            tb_sda_drive = 1'b0; // Release SDA
            #(CLK_PERIOD/2) scl = 1'b1;
            #(CLK_PERIOD/4);
            // Check sda_o matches expected bit (0x55 bits: 0,1,0,1,0,1,0,1)
            // MSB first: bit 7 is 0, bit 6 is 1, etc.
            reg expected_bit;
            expected_bit = (8'h55 >> i) & 1'b1;
            // sda_o should be the inverse of the bit? No, sda_o is the value driven.
            // In the DUT, sda_o is assigned as ~sr[7] for data transmission? 
            // Let's check the spec: "sda_o: A register controlling the output state of the SDA line."
            // Typically, sda_o = 0 drives SDA low, sda_o = 1 releases SDA.
            // When transmitting data, the DUT sets sda_o to the bit value? Or inverted?
            // The spec says: "The SDA line is driven low when sda_o is 0, and released (high-impedance) when sda_o is 1."
            // So to send a 0 bit, sda_o = 0; to send a 1 bit, sda_o = 1 (released, pull-up makes it high).
            // Therefore, sda_o should equal the bit value being sent? No, if sda_o=0 drives low, that's a 0 bit.
            // If sda_o=1 releases, pull-up makes it high, that's a 1 bit.
            // So sda_o should be equal to the bit value? Actually, sda_o=0 -> SDA low (0), sda_o=1 -> SDA high (1).
            // So sda_o matches the bit value.
            if (sda_o_internal !== expected_bit) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o expected %b for data bit %d, got %b", expected_bit, 7-i, sda_o_internal);
            end
            // Check SDA line matches expected bit
            if (sda !== expected_bit) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA expected %b for data bit %d, got %b", expected_bit, 7-i, sda);
            end
            #(CLK_PERIOD/4);
            scl = 1'b0;
            #(CLK_PERIOD/2);
        end

        // Send NACK
        tb_sda_drive = 1'b1;
        tb_sda_value = 1'b1; // NACK
        scl_pulse(1);
        tb_sda_drive = 1'b0;

        stop_condition();

        $display("Test 3 PASSED");

        // ------------------------------------------------------------
        // Test 4: SDA released during address reception (sda_o=1)
        // ------------------------------------------------------------
        $display("Test 4: SDA released during address reception");

        start_condition();
        // Send address bits, during which DUT should not drive SDA (sda_o=1)
        for (i = 7; i >= 0; i = i - 1) begin
            tb_sda_drive = 1'b1;
            tb_sda_value = {I2C_ADR, 1'b0}[i];
            #(CLK_PERIOD/2) scl = 1'b1;
            #(CLK_PERIOD/4);
            // Check sda_o is 1 (released)
            if (sda_o_internal !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o expected 1 during address reception, got %b", sda_o_internal);
            end
            // Check SDA matches what we drive (not pulled low by DUT)
            if (sda !== tb_sda_value) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA expected %b during address reception, got %b", tb_sda_value, sda);
            end
            #(CLK_PERIOD/4);
            scl = 1'b0;
            #(CLK_PERIOD/2);
        end

        // ACK phase: DUT will drive low
        tb_sda_drive = 1'b0;
        #(CLK_PERIOD/2) scl = 1'b1;
        #(CLK_PERIOD/4);
        if (sda_o_internal !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o expected 0 during ACK, got %b", sda_o_internal);
        end
        #(CLK_PERIOD/4);
        scl = 1'b0;
        #(CLK_PERIOD/2);

        // Complete transaction
        send_byte(8'h00, 1);
        send_byte(8'h00, 1);
        stop_condition();

        $display("Test 4 PASSED");

        // ------------------------------------------------------------
        // Test 5: SDA driven low for multiple ACKs in a row
        // ------------------------------------------------------------
        $display("Test 5: Multiple ACKs");

        start_condition();
        send_byte({I2C_ADR, 1'b0}, 1); // ACK
        send_byte(8'h02, 1); // ACK
        send_byte(8'hAA, 1); // ACK
        stop_condition();

        // If we got here without fatal, ACKs were driven low correctly
        $display("Test 5 PASSED");

        // ------------------------------------------------------------
        // Test 6: SDA release after ACK (sda_o goes back to 1)
        // ------------------------------------------------------------
        $display("Test 6: SDA release after ACK");

        start_condition();
        // Send address
        for (i = 7; i >= 0; i = i - 1) begin
            tb_sda_drive = 1'b1;
            tb_sda_value = {I2C_ADR, 1'b0}[i];
            scl_pulse(1);
        end
        // ACK phase
        tb_sda_drive = 1'b0;
        scl_pulse(1); // This includes the ACK bit clock
        // After ACK, DUT should release SDA (sda_o=1) before next bit
        // We are now at the start of the next byte (memory address)
        // Check sda_o is 1
        #10;
        if (sda_o_internal !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o expected 1 after ACK, got %b", sda_o_internal);
        end
        // Complete transaction
        send_byte(8'h00, 1);
        send_byte(8'h00, 1);
        stop_condition();

        $display("Test 6 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_SDA_OUTPUT_CONTROL]");
        $finish;
    end

endmodule
