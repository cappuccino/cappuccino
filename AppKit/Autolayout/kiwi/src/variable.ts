import type {Expression} from './expression.js'

type Callback = (value: number, previousValue: number) => void
function newExpression(...args: any[]): Expression {
	const ctor = Variable._Expression
	if (ctor === undefined) throw new Error('Expression is not registered: import kiwi from its entry point')
	return new ctor(...args)
}
/**
 * The primary user constraint variable.
 *
 * @class
 * @param {String} [name=""] The name to associated with the variable.
 */
export class Variable {
	constructor(name: string = '') {
		this._name = name
	}

	/**
	 * Returns the unique id number of the variable.
	 * @private
	 */
	public id(): number {
		return this._id
	}

	/**
	 * Returns the name of the variable.
	 *
	 * @return {String} name of the variable
	 */
	public name(): string {
		return this._name
	}

	/**
	 * Set the name of the variable.
	 *
	 * @param {String} name Name of the variable
	 */
	public setName(name: string): void {
		this._name = name
	}

	/**
	 * Returns the user context object of the variable.
	 * @private
	 */
	public context(): any {
		return this._context
	}

	/**
	 * Set the user context object of the variable.
	 * @private
	 */
	public setContext(context: any): void {
		this._context = context
	}

	/**
	 * Returns the user owner string of the variable.
	 * @private
	 */
	public owner(): string | undefined {
		return this._owner
	}

	/**
	 * Set the user context object of the variable.
	 * @private
	 */
	public setOwner(owner: string): void {
		this._owner = owner
	}

	public addToGroup(group: any | undefined, groupFlag: number): void {
		this._group = group
		this._groupFlag = groupFlag
	}

	/**
	 * Returns the value of the variable.
	 *
	 * @return {Number} Calculated value
	 */
	public value(): number {
		return this._value
	}

	/**
	 * Set the value of the variable.
	 * @private
	 */
	public setValue(value: number): void {
		var previousValue = this._value
		this._value = value
		if (this._callback && previousValue !== value) {
			this._callback(value, previousValue)
		}
	}

	/**
	 * Set a callback for whenever the value changes.
	 *
	 * @param {function(number,number):void} callback to call whenever the variable value changes
	 */
	public subscribe(callback: Callback): void {
		this._callback = callback
	}

	/**
	 * Stops the variable from calling the callback when the variable value
	 * changes.
	 */
	public unsubscribe(): void {
		this._callback = undefined
	}

	/**
	 * Creates a new Expression by adding a number, variable or expression
	 * to the variable.
	 *
	 * @param {Number|Variable|Expression} value Value to add.
	 * @return {Expression} expression
	 */
	public plus(value: number | Variable | Expression): Expression {
		return newExpression(this, value)
	}

	/**
	 * Creates a new Expression by substracting a number, variable or expression
	 * from the variable.
	 *
	 * @param {Number|Variable|Expression} value Value to substract.
	 * @return {Expression} expression
	 */
	public minus(value: number | Variable | Expression): Expression {
		return newExpression(this, typeof value === 'number' ? -value : [-1, value])
	}

	/**
	 * Creates a new Expression by multiplying with a fixed number.
	 *
	 * @param {Number} coefficient Coefficient to multiply with.
	 * @return {Expression} expression
	 */
	public multiply(coefficient: number): Expression {
		return newExpression([coefficient, this])
	}

	/**
	 * Creates a new Expression by dividing with a fixed number.
	 *
	 * @param {Number} coefficient Coefficient to divide by.
	 * @return {Expression} expression
	 */
	public divide(coefficient: number): Expression {
		return newExpression([1 / coefficient, this])
	}

	/**
	 * Returns the JSON representation of the variable.
	 * @private
	 */
	public toJSON(): any {
		return {
			name: this._name,
			value: this._value,
		}
	}

	public toString(): string {
		const info = [this._owner, this._name].reduce((p : any, n: string | undefined) => {
			return (n?.length) ? [...p, n] : p
		}, []).join('.')

		return '[' + info + ':' + this._value + ']'
	}

	/** @private Renseigné par expression.ts. */
	static _Expression: (new (...args: any[]) => Expression) | undefined = undefined
	private _name: string
	public _value: number = 0.0
	private _context: any = undefined
	private _owner?: string = undefined
	public _group: any | undefined = undefined
	public _groupFlag: number = 0
	private _id: number = VarId++
	public _callback: Callback | undefined = undefined
}

/**
 * The internal variable id counter.
 * @private
 */
let VarId = 0
