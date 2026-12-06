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
            #(T_HALF/2);
            ack = sda;
            #(T_HALF/2);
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
                #(T_HALF/2);
                data[i] = sda;
                #(T_HALF/2);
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
        input [80*8-1:0] context;
        begin
            #10;
            // sda_o is internal; we check that sda is low when DUT should drive low
            if (sda !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 0 (driven low) during %0s, but is %b", context, sda);
            end
        end
    endtask

    // Task: Check SDA is released (sda_o == 1) by observing sda line with pull-up
    task automatic check_sda_released;
        input [80*8-1:0] context;
        begin
            #10;
            // When DUT releases, sda should be pulled high by pullup
            // unless master is driving it low. We check when master is not driving.
            if (sda !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 1 (released/pulled up) during %0s, but is %b", context, sda);
            end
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
        // Test 1: SDA driven low during ACK after address match
        // ------------------------------------------------------------
        $display("Test 1: SDA driven low during ACK after address match");
        start_condition();
        sda_drive = 1;
        for (i = 7; i >= 1; i = i - 1) begin
            sda_value = I2C_ADR[i-1];
            #(T_HALF);
            scl = 1;
            #(T_HALF);
            scl = 0;
            #(T_HALF);
        end
        sda_value = 1'b0;
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        scl = 0;
        #(T_HALF);
        sda_drive = 0;
        #(T_HALF);
        scl = 1;
        #(T_HALF/2);
        check_sda_driven_low("ACK after address match");
        #(T_HALF/2);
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
        #(T_HALF);
        scl = 1;
        #(T_HALF/2);
        check_sda_driven_low("ACK after memory address");
        #(T_HALF/2);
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
        #(T_HALF);
        scl = 1;
        #(T_HALF/2);
        check_sda_driven_low("ACK after data write");
        #(T_HALF/2);
        scl = 0;
        #(T_HALF);
        stop_condition();

        // ------------------------------------------------------------
        // Test 4: SDA driven low during data read (slave transmitting 0 bits)
        // ------------------------------------------------------------
        $display("Test 4: SDA driven low during data read (transmitting 0)");
        write_mem(8'h00, 8'hAA);
        start_condition();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address for read");
        send_byte(8'h00, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on mem address for read");
        start_condition();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on read address");
        sda_drive = 0;
        // First bit (MSB = 1)
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        scl = 0;
        #(T_HALF);
        // Second bit (0) - check here
        #(T_HALF);
        scl = 1;
        #(T_HALF/2);
        if (sda !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 0 when transmitting data bit 0, but is %b", sda);
        end
        #(T_HALF/2);
        scl = 0;
        #(T_HALF);
        // Finish remaining bits and send NACK
        for (i = 5; i >= 0; i = i - 1) begin
            #(T_HALF);
            scl = 1;
            #(T_HALF);
            scl = 0;
            #(T_HALF);
        end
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
        // Test 5: SDA released when slave is not driving
        // ------------------------------------------------------------
        $display("Test 5: SDA released when slave is not driving");
        stop_condition();
        #100;
        check_sda_released("after stop condition (idle)");

        start_condition();
        send_byte({7'b1111111, 1'b0}, ack);
        #100;
        check_sda_released("after NACK on non-matching address");
        stop_condition();

        // ------------------------------------------------------------
        // Test 6: SDA released during master-driven periods in write
        // ------------------------------------------------------------
        $display("Test 6: SDA released during master-driven periods in write");
        start_condition();
        sda_drive = 1;
        sda_value = I2C_ADR[6];
        #(T_HALF);
        scl = 1;
        #(T_HALF/2);
        check_sda_released("during master driving address bit");
        #(T_HALF/2);
        scl = 0;
        #(T_HALF);
        stop_condition();

        // ------------------------------------------------------------
        // Test 7: SDA released when slave transmits 1 bit
        // ------------------------------------------------------------
        $display("Test 7: SDA released when slave transmits 1 bit");
        write_mem(8'h01, 8'h55);
        start_condition();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address for read test 7");
        send_byte(8'h01, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on mem address for read test 7");
        start_condition();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on read address test 7");
        sda_drive = 0;
        // First bit (MSB = 0)
        #(T_HALF);
        scl = 1;
        #(T_HALF/2);
        if (sda !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 0 when transmitting 0 (MSB of 0x55)");
        #(T_HALF/2);
        scl = 0;
        #(T_HALF);
        // Second bit (1) - check released
        #(T_HALF);
        scl = 1;
        #(T_HALF/2);
        if (sda !== 1'b1) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 1 (pulled up) when slave releases for bit 1, but is %b", sda);
        #(T_HALF/2);
        scl = 0;
        #(T_HALF);
        // Finish remaining bits and send NACK
        for (i = 5; i >= 0; i = i - 1) begin
            #(T_HALF);
            scl = 1;
            #(T_HALF);
            scl = 0;
            #(T_HALF);
        end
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
        // Test 8: SDA driven low for ACK after read address
        // ------------------------------------------------------------
        $display("Test 8: SDA driven low for ACK after read address");
        start_condition();
        sda_drive = 1;
        for (i = 7; i >= 1; i = i - 1) begin
            sda_value = I2C_ADR[i-1];
            #(T_HALF);
            scl = 1;
            #(T_HALF);
            scl = 0;
            #(T_HALF);
        end
        sda_value = 1'b1;
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        scl = 0;
        #(T_HALF);
        sda_drive = 0;
        #(T_HALF);
        scl = 1;
        #(T_HALF/2);
        check_sda_driven_low("ACK after read address");
        #(T_HALF/2);
        scl = 0;
        #(T_HALF);
        stop_condition();

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_SDA_OUTPUT_CONTROL]");
        $finish;
    end

endmodule
