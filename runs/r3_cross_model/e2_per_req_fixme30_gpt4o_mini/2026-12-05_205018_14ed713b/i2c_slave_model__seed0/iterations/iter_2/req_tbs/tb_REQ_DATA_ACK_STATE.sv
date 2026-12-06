module tb_REQ_DATA_ACK_STATE;

    // DUT signals
    logic scl;
    logic sda;

    // Instantiate the DUT
    i2c_slave_model dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // Task to drive SDA line
    task drive_sda(input logic value);
        begin
            sda = value;
            #5; // Wait for a clock cycle
        end
    endtask

    // Task to perform a start condition
    task start_condition();
        begin
            drive_sda(1); // SDA high
            #5; // Wait for clock
            drive_sda(0); // SDA low
            #5; // Wait for clock
        end
    endtask

    // Task to perform a stop condition
    task stop_condition();
        begin
            drive_sda(0); // SDA low
            #5; // Wait for clock
            drive_sda(1); // SDA high
            #5; // Wait for clock
        end
    endtask

    // Task to send a byte
    task send_byte(input logic [7:0] byte);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                drive_sda(byte[i]); // Send each bit
                #5; // Wait for clock
            end
            drive_sda(0); // Acknowledge bit
            #5; // Wait for clock
        end
    endtask

    // Task to read acknowledgment
    task read_ack();
        begin
            drive_sda(1); // Release SDA for ACK
            #5; // Wait for clock
            if (sda !== 0) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Acknowledgment not received after data byte.");
            end
            drive_sda(1); // Release SDA
            #5; // Wait for clock
        end
    endtask

    // Test procedure
    initial begin
        // Initialize SDA
        sda = 1'bz; // High impedance state

        // Test case: Read operation with continue
        start_condition();
        send_byte(8'b00100000); // Address with R/W bit for read
        read_ack(); // Expect ACK
        send_byte(8'hAA); // Send data byte
        read_ack(); // Expect ACK for data byte
        #5; // Wait for state update
        if (dut.state !== dut.data) begin
            $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Expected state=data after read continue.");
        end
        stop_condition();

        // Test case: Read operation with stop
        start_condition();
        send_byte(8'b00100000); // Address with R/W bit for read
        read_ack(); // Expect ACK
        send_byte(8'hAA); // Send data byte
        drive_sda(1); // Release SDA for stop
        #5; // Wait for clock
        stop_condition();
        #5; // Wait for state update
        if (dut.state !== dut.idle) begin
            $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Expected state=idle after stop condition.");
        end

        // Test case: Write operation with continue
        start_condition();
        send_byte(8'b00100000); // Address with R/W bit for write
        read_ack(); // Expect ACK
        send_byte(8'h55); // Send data byte
        read_ack(); // Expect ACK for data byte
        #5; // Wait for state update
        if (dut.state !== dut.data) begin
            $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Expected state=data after write continue.");
        end
        stop_condition();

        // All tests passed
        $display("PASS: [REQ_DATA_ACK_STATE]");
        $finish;
    end

endmodule
