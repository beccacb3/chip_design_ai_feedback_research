module tb_REQ_START_STOP_DETECTION;

    // DUT signals
    logic scl;
    logic sda;
    logic sda_drive; // Control signal for driving SDA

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

    // Task to drive SDA signal
    task drive_sda(input logic value);
        begin
            sda_drive = value; // Control the driving of SDA
            #5; // Wait for a clock cycle
        end
    endtask

    // Task to check start condition
    task check_start_condition();
        #5; // Wait for DUT to process
        if (dut.sta !== 1'b1 || dut.sto !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Start condition not detected correctly.");
        end
    endtask

    // Task to check stop condition
    task check_stop_condition();
        #5; // Wait for DUT to process
        if (dut.sto !== 1'b1 || dut.sta !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Stop condition not detected correctly.");
        end
    endtask

    // Test sequence
    initial begin
        // Initialize SDA to high
        sda_drive = 1'b0; // SDA is high (not driven)
        #10; // Wait for some time

        // Test Start Condition
        drive_sda(1'b1); // SDA goes low
        #5; // Wait for SCL high
        drive_sda(1'b0); // Drive SDA low
        check_start_condition();

        // Test Stop Condition
        drive_sda(1'b1); // SDA goes high
        check_stop_condition();

        // Test low clock with SDA low
        drive_sda(1'b0); // SDA remains low
        #5; // Wait for SCL high
        if (dut.sta !== 1'b0 || dut.sto !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Low clock with SDA low not handled correctly.");
        end

        // Test low clock with SDA high
        drive_sda(1'b1); // SDA goes high
        #5; // Wait for SCL high
        if (dut.sta !== 1'b0 || dut.sto !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Low clock with SDA high not handled correctly.");
        end

        // Final check for reset state
        if (dut.i2c_reset !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] i2c_reset not asserted after start/stop conditions.");
        end

        // If all checks pass
        $display("PASS: [REQ_START_STOP_DETECTION]");
        $finish;
    end

endmodule
