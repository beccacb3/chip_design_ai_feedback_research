module tb_REQ_SLAVE_ACK_STATE;

    // DUT signals
    logic scl;
    logic sda;

    // DUT instance
    i2c_slave_model dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // SDA control
    initial begin
        sda = 1'bz; // High impedance
    end

    // Task to simulate start condition
    task start_condition();
        begin
            sda = 1; #1; // Ensure SDA is high
            sda = 0; #1; // Start condition: SDA goes low
            @(posedge scl); // Wait for SCL to go high
        end
    endtask

    // Task to simulate stop condition
    task stop_condition();
        begin
            @(posedge scl); // Wait for SCL to go high
            sda = 0; #1; // SDA goes low
            sda = 1; #1; // Stop condition: SDA goes high
        end
    endtask

    // Task to write a byte
    task write_byte(input logic [7:0] byte);
        integer i;
        begin
            for (i = 0; i < 8; i++) begin
                sda = byte[7-i]; // Send MSB first
                @(posedge scl); // Wait for SCL to go high
            end
            sda = 0; // Acknowledge bit
            @(posedge scl); // Wait for SCL to go high
            sda = 1'bz; // Release SDA
        end
    endtask

    // Task to read a byte
    task read_byte(output logic [7:0] byte);
        integer i;
        begin
            byte = 8'b0;
            for (i = 0; i < 8; i++) begin
                @(posedge scl); // Wait for SCL to go high
                byte[7-i] = sda; // Read MSB first
            end
            sda = 0; // Acknowledge bit
            @(posedge scl); // Wait for SCL to go high
            sda = 1'bz; // Release SDA
        end
    endtask

    // Test procedure
    initial begin
        // Test read after ack
        start_condition();
        write_byte(8'b00100000); // Address with R/W bit 0 (write)
        @(posedge scl); // Wait for SCL to go high
        sda = 0; // Acknowledge
        @(posedge scl); // Wait for SCL to go high
        write_byte(8'h00); // Memory address to read from
        @(posedge scl); // Wait for SCL to go high
        sda = 0; // Acknowledge
        @(posedge scl); // Wait for SCL to go high
        sda = 1'bz; // Release SDA for read
        read_byte(); // Read data from memory
        @(posedge scl); // Wait for SCL to go high
        sda = 0; // Acknowledge
        @(posedge scl); // Wait for SCL to go high
        #1; // Allow time for state transition

        // Check if the DUT transitioned to data state after read ack
        if (dut.state !== dut.data) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Expected state to be data after read ack, got %b", dut.state);
        end

        // Test write after ack
        start_condition();
        write_byte(8'b00100000); // Address with R/W bit 0 (write)
        @(posedge scl); // Wait for SCL to go high
        sda = 0; // Acknowledge
        @(posedge scl); // Wait for SCL to go high
        write_byte(8'h01); // Memory address to write to
        @(posedge scl); // Wait for SCL to go high
        sda = 0; // Acknowledge
        @(posedge scl); // Wait for SCL to go high
        write_byte(8'hAA); // Data to write
        @(posedge scl); // Wait for SCL to go high
        sda = 0; // Acknowledge
        stop_condition();

        // Check if the DUT transitioned to get_mem_adr state after write ack
        @(posedge scl); // Wait for SCL to go high
        #1; // Allow time for state transition
        if (dut.state !== dut.get_mem_adr) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Expected state to be get_mem_adr after write ack, got %b", dut.state);
        end

        $display("PASS: [REQ_SLAVE_ACK_STATE]");
        $finish;
    end

endmodule
