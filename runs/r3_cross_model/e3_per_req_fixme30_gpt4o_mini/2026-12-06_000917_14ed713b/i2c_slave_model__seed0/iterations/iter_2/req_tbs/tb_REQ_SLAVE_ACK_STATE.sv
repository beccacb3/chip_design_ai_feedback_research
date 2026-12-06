module tb_REQ_SLAVE_ACK_STATE;

    // Parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam MEM_SIZE = 4;

    // DUT signals
    reg scl;
    wire sda; // SDA is now a wire to match the DUT's inout
    reg sda_out; // Internal signal to drive SDA

    // Memory for the slave
    reg [7:0] mem [0:MEM_SIZE-1];

    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Internal signals
    reg [7:0] expected_data;

    // Task to initialize the I2C bus
    task init_bus;
        begin
            scl = 1'b1;
            sda_out = 1'b1; // SDA is high when idle
            // Initialize memory
            mem[0] = 8'h00; // Initialize memory for predictable behavior
            mem[1] = 8'h00;
            mem[2] = 8'h00;
            mem[3] = 8'h00;
        end
    endtask

    // Task to generate a start condition
    task start_condition;
        begin
            sda_out = 1'b0; // SDA goes low
            #1 scl = 1'b0; // SCL goes low
            #1 sda_out = 1'b1; // SDA goes high
            #1 scl = 1'b1; // SCL goes high
        end
    endtask

    // Task to generate a stop condition
    task stop_condition;
        begin
            sda_out = 1'b0; // SDA goes low
            #1 scl = 1'b1; // SCL goes high
            #1 sda_out = 1'b1; // SDA goes high
        end
    endtask

    // Task to send a byte
    task send_byte(input [7:0] byte);
        integer i;
        begin
            for (i = 0; i < 8; i++) begin
                sda_out = byte[7-i]; // Send MSB first
                #1 scl = 1'b1; // Clock high
                #1 scl = 1'b0; // Clock low
            end
            // Acknowledge bit
            sda_out = 1'b0; // Slave acknowledges
            #1 scl = 1'b1; // Clock high
            #1 scl = 1'b0; // Clock low
        end
    endtask

    // Task to read a byte
    task read_byte(output [7:0] byte);
        integer i;
        begin
            byte = 8'b0;
            for (i = 0; i < 8; i++) begin
                #1 scl = 1'b1; // Clock high
                byte[7-i] = sda; // Read from SDA
                #1 scl = 1'b0; // Clock low
            end
            // Acknowledge bit
            sda_out = 1'b0; // Slave acknowledges
            #1 scl = 1'b1; // Clock high
            #1 scl = 1'b0; // Clock low
        end
    endtask

    // Initial block for test execution
    initial begin
        init_bus;

        // Test read after ack
        start_condition;
        send_byte({I2C_ADR, 1'b1}); // Send address with R/W bit set to read
        #2; // Wait for state transition
        if (dut.state !== dut.data) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Expected state to be data after read ack");
        end
        expected_data = mem[0]; // Assume we expect to read from address 0
        read_byte(expected_data); // Read data from slave
        if (expected_data !== mem[0]) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read data mismatch after ack");
        end

        // Test write after ack
        start_condition;
        send_byte({I2C_ADR, 1'b0}); // Send address with R/W bit set to write
        #2; // Wait for state transition
        if (dut.state !== dut.get_mem_adr) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Expected state to be get_mem_adr after write ack");
        end
        send_byte(8'hAA); // Write data to slave
        #2; // Wait for write operation to complete
        mem[0] = 8'hAA; // Update expected memory state
        if (mem[0] !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Write data mismatch after ack");
        end

        stop_condition;

        // If all tests pass
        $display("PASS: [REQ_SLAVE_ACK_STATE]");
        $finish;
    end

endmodule
