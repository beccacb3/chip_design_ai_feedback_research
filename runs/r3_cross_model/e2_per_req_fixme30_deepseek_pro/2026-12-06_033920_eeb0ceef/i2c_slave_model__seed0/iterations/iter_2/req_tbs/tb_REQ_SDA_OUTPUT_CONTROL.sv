module tb_REQ_SDA_OUTPUT_CONTROL;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal DUT signal access (for checking sda_o)
    wire sda_o_internal;
    assign sda_o_internal = tb_REQ_SDA_OUTPUT_CONTROL.dut.sda_o;

    // Pull-up resistor model for SDA line
    reg tb_sda_drive;
    reg tb_sda_value;
    assign sda = tb_sda_drive ? tb_sda_value : 1'bz;
    pullup(sda);

    // Instantiate DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    localparam CLK_PERIOD = 100;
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
            tb_sda_drive = 1'b0;
            #(CLK_PERIOD/2);
        end
    endtask

    // Task to send a byte (MSB first) and optionally check ack
    task send_byte;
        input [7:0] data;
        input check_ack;
        integer k;
        begin
            for (k = 7; k >= 0; k = k - 1) begin
                tb_sda_drive = 1'b1;
                tb_sda_value = data[k];
                scl_pulse(1);
            end
            tb_sda_drive = 1'b0;
            scl_pulse(1);
            if (check_ack) begin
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
        input send_ack;
        integer k;
        begin
            data = 8'h00;
            for (k = 7; k >= 0; k = k - 1) begin
                tb_sda_drive = 1'b0;
                #(CLK_PERIOD/2) scl = 1'b1;
                #(CLK_PERIOD/4);
                data[k] = sda;
                #(CLK_PERIOD/4);
                scl = 1'b0;
                #(CLK_PERIOD/2);
            end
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
            send_byte({I2C_ADR, 1'b0}, 1);
            send_byte(mem_addr, 1);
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
            send_byte({I2C_ADR, 1'b0}, 1);
            send_byte(mem_addr, 1);
            stop_condition();
            start_condition();
            send_byte({I2C_ADR, 1'b1}, 1);
            read_byte(data, 0);
            stop_condition();
        end
    endtask

    // Main test sequence
    initial begin
        // Declare all local variables at the top
        reg [7:0] addr_byte;
        reg [7:0] read_data;
        reg expected_bit;
        integer bit_idx;

        // Initialize signals
        scl = 1'b0;
        tb_sda_drive = 1'b0;
        tb_sda_value = 1'b0;

        #100;

        // ------------------------------------------------------------
        // Test 1: SDA driven low when sda_o is 0 (ACK scenario)
        // ------------------------------------------------------------
        $display("Test 1: SDA driven low during ACK");

        write_mem(8'h00, 8'hAA);

        start_condition();
        addr_byte = {I2C_ADR, 1'b0};
        for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
            tb_sda_drive = 1'b1;
            tb_sda_value = addr_byte[bit_idx];
            scl_pulse(1);
        end
        tb_sda_drive = 1'b0;
        #(CLK_PERIOD/2) scl = 1'b1;
        #(CLK_PERIOD/4);
        if (sda_o_internal !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o expected 0 during ACK, got %b", sda_o_internal);
        end
        if (sda !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA expected low during ACK, got %b", sda);
        end
        #(CLK_PERIOD/4);
        scl = 1'b0;
        #(CLK_PERIOD/2);

        send_byte(8'h00, 1);
        send_byte(8'h00, 1);
        stop_condition();

        $display("Test 1 PASSED");

        // ------------------------------------------------------------
        // Test 2: SDA released (high-impedance) when sda_o is 1
        // ------------------------------------------------------------
        $display("Test 2: SDA released when sda_o is 1");

        stop_condition();
        #100;

        if (sda_o_internal !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o expected 1 in idle, got %b", sda_o_internal);
        end

        tb_sda_drive = 1'b1;
        tb_sda_value = 1'b1;
        #10;
        if (sda !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA expected high when sda_o=1 and external drive high, got %b", sda);
        end

        tb_sda_value = 1'b0;
        #10;
        if (sda !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA expected low when sda_o=1 and external drive low, got %b", sda);
        end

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

        write_mem(8'h01, 8'h55);

        start_condition();
        send_byte({I2C_ADR, 1'b0}, 1);
        send_byte(8'h01, 1);
        stop_condition();
        start_condition();
        send_byte({I2C_ADR, 1'b1}, 1);

        for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
            tb_sda_drive = 1'b0;
            #(CLK_PERIOD/2) scl = 1'b1;
            #(CLK_PERIOD/4);
            expected_bit = (8'h55 >> bit_idx) & 1'b1;
            if (sda_o_internal !== expected_bit) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o expected %b for data bit %d, got %b", expected_bit, 7-bit_idx, sda_o_internal);
            end
            if (sda !== expected_bit) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA expected %b for data bit %d, got %b", expected_bit, 7-bit_idx, sda);
            end
            #(CLK_PERIOD/4);
            scl = 1'b0;
            #(CLK_PERIOD/2);
        end

        tb_sda_drive = 1'b1;
        tb_sda_value = 1'b1;
        scl_pulse(1);
        tb_sda_drive = 1'b0;

        stop_condition();

        $display("Test 3 PASSED");

        // ------------------------------------------------------------
        // Test 4: SDA released during address reception (sda_o=1)
        // ------------------------------------------------------------
        $display("Test 4: SDA released during address reception");

        start_condition();
        addr_byte = {I2C_ADR, 1'b0};
        for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
            tb_sda_drive = 1'b1;
            tb_sda_value = addr_byte[bit_idx];
            #(CLK_PERIOD/2) scl = 1'b1;
            #(CLK_PERIOD/4);
            if (sda_o_internal !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o expected 1 during address reception, got %b", sda_o_internal);
            end
            if (sda !== tb_sda_value) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA expected %b during address reception, got %b", tb_sda_value, sda);
            end
            #(CLK_PERIOD/4);
            scl = 1'b0;
            #(CLK_PERIOD/2);
        end

        tb_sda_drive = 1'b0;
        #(CLK_PERIOD/2) scl = 1'b1;
        #(CLK_PERIOD/4);
        if (sda_o_internal !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o expected 0 during ACK, got %b", sda_o_internal);
        end
        #(CLK_PERIOD/4);
        scl = 1'b0;
        #(CLK_PERIOD/2);

        send_byte(8'h00, 1);
        send_byte(8'h00, 1);
        stop_condition();

        $display("Test 4 PASSED");

        // ------------------------------------------------------------
        // Test 5: SDA driven low for multiple ACKs in a row
        // ------------------------------------------------------------
        $display("Test 5: Multiple ACKs");

        start_condition();
        send_byte({I2C_ADR, 1'b0}, 1);
        send_byte(8'h02, 1);
        send_byte(8'hAA, 1);
        stop_condition();

        $display("Test 5 PASSED");

        // ------------------------------------------------------------
        // Test 6: SDA release after ACK (sda_o goes back to 1)
        // ------------------------------------------------------------
        $display("Test 6: SDA release after ACK");

        start_condition();
        addr_byte = {I2C_ADR, 1'b0};
        for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
            tb_sda_drive = 1'b1;
            tb_sda_value = addr_byte[bit_idx];
            scl_pulse(1);
        end
        tb_sda_drive = 1'b0;
        scl_pulse(1);
        #10;
        if (sda_o_internal !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o expected 1 after ACK, got %b", sda_o_internal);
        end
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
