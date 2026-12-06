module tb_REQ_SDA_OUTPUT_CONTROL;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Instantiate DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Pull-up resistor model for SDA (weak pull-up)
    pullup(sda);

    // Clock generation
    localparam CLK_PERIOD = 100;
    localparam T_HALF = CLK_PERIOD / 2;

    // Test control
    reg sda_drive;
    reg sda_value;

    // SDA driver: only drive when sda_drive is 1
    assign sda = sda_drive ? sda_value : 1'bz;

    // Task: Generate a start condition
    task automatic start_condition;
        sda_drive = 1;
        sda_value = 1;
        scl = 1;
        #(T_HALF);
        sda_value = 0;
        #(T_HALF);
        scl = 0;
        #(T_HALF);
    endtask

    // Task: Generate a stop condition
    task automatic stop_condition;
        sda_drive = 1;
        sda_value = 0;
        scl = 0;
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        sda_value = 1;
        #(T_HALF);
        scl = 0;
        #(T_HALF);
        sda_drive = 0;
    endtask

    // Task: Send a byte and check ACK
    task automatic send_byte;
        input [7:0] data;
        output reg ack;
        integer i;
        begin
            sda_drive = 1;
            for (i = 7; i >= 0; i = i - 1) begin
                sda_value = data[i];
                #(T_HALF);
                scl = 1;
                #(T_HALF);
                scl = 0;
                #(T_HALF);
            end
            // Release SDA for ACK bit
            sda_drive = 0;
            #(T_HALF);
            scl = 1;
            #(T_HALF);
            ack = sda;
            scl = 0;
            #(T_HALF);
        end
    endtask

    // Task: Read a byte from slave and send ACK/NACK
    task automatic read_byte;
        output reg [7:0] data;
        input reg send_ack;
        integer i;
        begin
            sda_drive = 0;
            for (i = 7; i >= 0; i = i - 1) begin
                #(T_HALF);
                scl = 1;
                #(T_HALF);
                data[i] = sda;
                scl = 0;
                #(T_HALF);
            end
            // Send ACK/NACK
            sda_drive = 1;
            sda_value = send_ack ? 1'b0 : 1'b1;
            #(T_HALF);
            scl = 1;
            #(T_HALF);
            scl = 0;
            #(T_HALF);
            sda_drive = 0;
        end
    endtask

    // Task: Write a byte to a memory address
    task automatic write_mem;
        input [7:0] addr;
        input [7:0] data;
        reg ack;
        begin
            start_condition();
            send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address write");
            send_byte(addr, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on memory address");
            send_byte(data, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on data write");
            stop_condition();
        end
    endtask

    // Task: Read a byte from a memory address
    task automatic read_mem;
        input [7:0] addr;
        output reg [7:0] data;
        reg ack;
        begin
            start_condition();
            send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address write for read");
            send_byte(addr, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on memory address for read");
            start_condition();
            send_byte({I2C_ADR, 1'b1}, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address read");
            read_byte(data, 1'b1);
            stop_condition();
        end
    endtask

    // Task: Check SDA is driven low (sda_o == 0) by observing sda line
    task automatic check_sda_driven_low;
        input string context;
        begin
            // Allow time for DUT internal #1 delays to settle
            #10;
            if (sda !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 0 (driven low) during %s, but is %b", context, sda);
            end
        end
    endtask

    // Task: Check SDA is released (sda_o == 1) by observing sda line with pull-up
    task automatic check_sda_released;
        input string context;
        begin
            // Allow time for DUT internal #1 delays and pull-up to settle
            #10;
            if (sda !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 1 (released/pulled up) during %s, but is %b", context, sda);
            end
        end
    endtask

    // Task: Send 7-bit address + R/W bit manually (for fine-grained control)
    task automatic send_address_rw;
        input [6:0] addr;
        input rw_bit;
        integer i;
        begin
            sda_drive = 1;
            // Send 7 address bits MSB first
            for (i = 6; i >= 0; i = i - 1) begin
                sda_value = addr[i];
                #(T_HALF);
                scl = 1;
                #(T_HALF);
                scl = 0;
                #(T_HALF);
            end
            // Send R/W bit
            sda_value = rw_bit;
            #(T_HALF);
            scl = 1;
            #(T_HALF);
            scl = 0;
            #(T_HALF);
            sda_drive = 0;
        end
    endtask

    // Main test sequence
    initial begin
        reg [7:0] read_data;
        reg ack;
        integer i;

        // Initialize
        scl = 0;
        sda_drive = 0;
        sda_value = 1;
        #100;

        // ------------------------------------------------------------
        // Test 1: SDA driven low during ACK after address match (write)
        // ------------------------------------------------------------
        $display("Test 1: SDA driven low during ACK after address match (write)");
        start_condition();
        send_address_rw(I2C_ADR, 1'b0);
        // DUT should now drive SDA low for ACK
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        check_sda_driven_low("ACK after address match (write)");
        scl = 0;
        #(T_HALF);
        stop_condition();

        // ------------------------------------------------------------
        // Test 2: SDA driven low during ACK after memory address
        // ------------------------------------------------------------
        $display("Test 2: SDA driven low during ACK after memory address");
        start_condition();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address");
        // Send memory address byte
        sda_drive = 1;
        for (i = 7; i >= 0; i = i - 1) begin
            sda_value = 1'b0;
            #(T_HALF);
            scl = 1;
            #(T_HALF);
            scl = 0;
            #(T_HALF);
        end
        sda_drive = 0;
        // DUT should drive SDA low for ACK
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        check_sda_driven_low("ACK after memory address");
        scl = 0;
        #(T_HALF);
        stop_condition();

        // ------------------------------------------------------------
        // Test 3: SDA driven low during ACK after data write
        // ------------------------------------------------------------
        $display("Test 3: SDA driven low during ACK after data write");
        start_condition();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address");
        send_byte(8'h00, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on mem address");
        // Send data byte
        sda_drive = 1;
        for (i = 7; i >= 0; i = i - 1) begin
            sda_value = 1'b1;
            #(T_HALF);
            scl = 1;
            #(T_HALF);
            scl = 0;
            #(T_HALF);
        end
        sda_drive = 0;
        // DUT should drive SDA low for ACK
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        check_sda_driven_low("ACK after data write");
        scl = 0;
        #(T_HALF);
        stop_condition();

        // ------------------------------------------------------------
        // Test 4: SDA driven low during data read (slave transmitting 0 bits)
        // ------------------------------------------------------------
        $display("Test 4: SDA driven low during data read (transmitting 0)");
        // Write known data to address 0
        write_mem(8'h00, 8'hAA);
        // Start read sequence
        start_condition();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address for read");
        send_byte(8'h00, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on mem address for read");
        start_condition();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on read address");
        // Slave will now transmit 0xAA (10101010)
        sda_drive = 0;
        // Bit 7 (MSB = 1): released
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        scl = 0;
        #(T_HALF);
        // Bit 6 (0): driven low
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        if (sda !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 0 when transmitting data bit 0 (bit 6 of 0xAA), but is %b", sda);
        end
        scl = 0;
        #(T_HALF);
        // Bit 5 (1): released
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        if (sda !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 1 when transmitting data bit 1 (bit 5 of 0xAA), but is %b", sda);
        end
        scl = 0;
        #(T_HALF);
        // Bit 4 (0): driven low
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        if (sda !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 0 when transmitting data bit 0 (bit 4 of 0xAA), but is %b", sda);
        end
        scl = 0;
        #(T_HALF);
        // Bit 3 (1): released
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        if (sda !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 1 when transmitting data bit 1 (bit 3 of 0xAA), but is %b", sda);
        end
        scl = 0;
        #(T_HALF);
        // Bit 2 (0): driven low
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        if (sda !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 0 when transmitting data bit 0 (bit 2 of 0xAA), but is %b", sda);
        end
        scl = 0;
        #(T_HALF);
        // Bit 1 (1): released
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        if (sda !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 1 when transmitting data bit 1 (bit 1 of 0xAA), but is %b", sda);
        end
        scl = 0;
        #(T_HALF);
        // Bit 0 (0): driven low
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        if (sda !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 0 when transmitting data bit 0 (bit 0 of 0xAA), but is %b", sda);
        end
        scl = 0;
        #(T_HALF);
        // Send NACK
        sda_drive = 1;
        sda_value = 1'b1;
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        scl = 0;
        #(T_HALF);
        sda_drive = 0;
        stop_condition();

        // ------------------------------------------------------------
        // Test 5: SDA released when slave is not driving (idle)
        // ------------------------------------------------------------
        $display("Test 5: SDA released when slave is not driving (idle)");
        stop_condition();
        #100;
        check_sda_released("after stop condition (idle)");

        // ------------------------------------------------------------
        // Test 6: SDA released after NACK on non-matching address
        // ------------------------------------------------------------
        $display("Test 6: SDA released after NACK on non-matching address");
        start_condition();
        send_byte({7'b1111111, 1'b0}, ack);
        // DUT should not ACK (SDA remains released)
        #100;
        check_sda_released("after NACK on non-matching address");
        stop_condition();

        // ------------------------------------------------------------
        // Test 7: SDA released during master-driven address bits
        // ------------------------------------------------------------
        $display("Test 7: SDA released during master-driven address bits");
        start_condition();
        sda_drive = 1;
        sda_value = I2C_ADR[6];
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        // Master is driving SDA high; DUT should not interfere
        check_sda_released("during master driving address bit high");
        scl = 0;
        #(T_HALF);
        // Drive a low bit
        sda_value = 1'b0;
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        // Master is driving SDA low; DUT should not interfere
        if (sda !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 0 when master drives low, but is %b", sda);
        end
        scl = 0;
        #(T_HALF);
        stop_condition();

        // ------------------------------------------------------------
        // Test 8: SDA driven low for ACK after read address
        // ------------------------------------------------------------
        $display("Test 8: SDA driven low for ACK after read address");
        start_condition();
        send_address_rw(I2C_ADR, 1'b1);
        // DUT should drive SDA low for ACK
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        check_sda_driven_low("ACK after read address");
        scl = 0;
        #(T_HALF);
        stop_condition();

        // ------------------------------------------------------------
        // Test 9: SDA released when slave transmits 1 bits (0x55 pattern)
        // ------------------------------------------------------------
        $display("Test 9: SDA released when slave transmits 1 bits (0x55 pattern)");
        write_mem(8'h01, 8'h55);
        start_condition();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address for read test 9");
        send_byte(8'h01, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on mem address for read test 9");
        start_condition();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on read address test 9");
        // Slave will transmit 0x55 (01010101)
        sda_drive = 0;
        // Bit 7 (MSB = 0): driven low
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        if (sda !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 0 when transmitting 0 (MSB of 0x55)");
        scl = 0;
        #(T_HALF);
        // Bit 6 (1): released
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        if (sda !== 1'b1) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 1 (pulled up) when slave releases for bit 1 (bit 6 of 0x55), but is %b", sda);
        scl = 0;
        #(T_HALF);
        // Bit 5 (0): driven low
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        if (sda !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 0 when transmitting 0 (bit 5 of 0x55)");
        scl = 0;
        #(T_HALF);
        // Bit 4 (1): released
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        if (sda !== 1'b1) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 1 (pulled up) when slave releases for bit 1 (bit 4 of 0x55), but is %b", sda);
        scl = 0;
        #(T_HALF);
        // Bit 3 (0): driven low
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        if (sda !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 0 when transmitting 0 (bit 3 of 0x55)");
        scl = 0;
        #(T_HALF);
        // Bit 2 (1): released
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        if (sda !== 1'b1) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 1 (pulled up) when slave releases for bit 1 (bit 2 of 0x55), but is %b", sda);
        scl = 0;
        #(T_HALF);
        // Bit 1 (0): driven low
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        if (sda !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 0 when transmitting 0 (bit 1 of 0x55)");
        scl = 0;
        #(T_HALF);
        // Bit 0 (1): released
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        if (sda !== 1'b1) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 1 (pulled up) when slave releases for bit 1 (bit 0 of 0x55), but is %b", sda);
        scl = 0;
        #(T_HALF);
        // Send NACK
        sda_drive = 1;
        sda_value = 1'b1;
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        scl = 0;
        #(T_HALF);
        sda_drive = 0;
        stop_condition();

        // ------------------------------------------------------------
        // Test 10: SDA released during stop condition
        // ------------------------------------------------------------
        $display("Test 10: SDA released during stop condition");
        start_condition();
        send_byte({I2C_ADR, 1'b0}, ack);
        stop_condition();
        #100;
        check_sda_released("after stop condition following write address");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_SDA_OUTPUT_CONTROL]");
        $finish;
    end

endmodule
