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
            sda = 0; // Pull SDA low
            @(posedge scl); // Wait for SCL to go high
            @(negedge scl); // Wait for SCL to go low
        end
    endtask

    // Task to simulate stop condition
    task stop_condition();
        begin
            @(negedge scl); // Wait for SCL to go low
            sda = 0; // Pull SDA low
            @(posedge scl); // Wait for SCL to go high
            sda = 1'bz; // Release SDA
        end
    endtask

    // Task to write a byte
    task write_byte(input logic [7:0] byte);
        integer i;
        begin
            for (i = 0; i < 8; i++) begin
                sda = byte[7 - i]; // Send MSB first
                @(posedge scl); // Wait for SCL to go high
                @(negedge scl); // Wait for SCL to go low
            end
            sda = 1'bz; // Release SDA for ACK
            @(posedge scl); // Wait for SCL to go high
            @(negedge scl); // Wait for SCL to go low
        end
    endtask

    // Task to read a byte
    task read_byte(output logic [7:0] byte);
        integer i;
        begin
            byte = 8'b0;
            sda = 1'bz; // Set SDA to high impedance for reading
            for (i = 0; i < 8; i++) begin
                @(posedge scl); // Wait for SCL to go high
                byte[7 - i] = sda; // Read bit
                @(negedge scl); // Wait for SCL to go low
            end
            sda = 0; // Send ACK
            @(posedge scl); // Wait for SCL to go high
            @(negedge scl); // Wait for SCL to go low
        end
    endtask

    // Test procedure
    initial begin
        // Test read after ack
        start_condition();
        write_byte({dut.I2C_ADR, 1'b0}); // Write operation
        @(posedge scl); // Wait for SCL to go high
        @(negedge scl); // Wait for SCL to go low
        
        // Check if in slave_ack state
        if (dut.state !== dut.slave_ack) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Expected state slave_ack after address match.");
        end
        
        // Now read data
        read_byte(); // Read data from memory
        // Introduce a delay to allow state transition
        @(posedge scl); // Wait for SCL to go high
        @(negedge scl); // Wait for SCL to go low
        
        // Check if in data state
        if (dut.state !== dut.data) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Expected state data after read operation.");
        end
        
        // Test write after ack
        start_condition();
        write_byte({dut.I2C_ADR, 1'b1}); // Read operation
        @(posedge scl); // Wait for SCL to go high
        @(negedge scl); // Wait for SCL to go low
        
        // Check if in slave_ack state
        if (dut.state !== dut.slave_ack) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Expected state slave_ack after address match.");
        end
        
        // Now write data
        write_byte(8'hAA); // Write data to memory
        // Introduce a delay to allow state transition
        @(posedge scl); // Wait for SCL to go high
        @(negedge scl); // Wait for SCL to go low
        
        // Check if in get_mem_adr state
        if (dut.state !== dut.get_mem_adr) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Expected state get_mem_adr after write operation.");
        end
        
        stop_condition(); // End the transaction
        
        $display("PASS: [REQ_SLAVE_ACK_STATE]");
        $finish;
    end

endmodule
